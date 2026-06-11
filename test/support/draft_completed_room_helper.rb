module DraftCompletedRoomHelper
  def create_stub_room!(status: :draft_completed)
    Room.create!(
      name: "Stub Room",
      code: SecureRandom.alphanumeric(6).upcase,
      max_human_players: 4,
      pick_time_seconds: 1,
      status: status,
      draft_completed_at: (status == :draft_completed ? Time.current : nil)
    )
  end

  def create_draft_completed_room!(tournament_size: Room::FULL_TOURNAMENT_SIZE)
    FootballPlayerTestPool.ensure!

    room = Room.create!(
      name: "Tournament Room",
      code: SecureRandom.alphanumeric(6).upcase,
      max_human_players: 4,
      pick_time_seconds: 1,
      status: :draft_completed,
      draft_completed_at: Time.current
    )

    formation = "4-3-3"
    positions = FormationService.positions_for(formation)
    now = Time.current
    players_by_position = DraftCompletedRoomHelper.position_player_pool
    position_indexes = Hash.new(0)
    taken_in_room = Set.new

    room_player_attrs = tournament_size.times.map do |index|
      {
        room_id: room.id,
        name: index.zero? ? "Host" : (index == 1 ? "Guest" : "Bot #{index}"),
        team_name: "Team #{index + 1}",
        kind: index < 2 ? "human" : "bot",
        is_host: index.zero?,
        formation: formation,
        draft_position: index + 1,
        created_at: now,
        updated_at: now
      }
    end

    room_player_ids = RoomPlayer.insert_all(room_player_attrs, returning: %w[id]).rows.map(&:first)

    drafted_attrs = []
    pick_number = 0

    slot_keys_by_position = FormationLayoutService.slots_for(formation)
      .group_by(&:position)
      .transform_values { |slots| slots.map(&:key) }
    slot_indexes = Hash.new(0)

    room_player_ids.each do |room_player_id|
      taken_normalized = Set.new

      positions.each do |position, count|
        count.times do
          pool = players_by_position.fetch(position)
          idx = position_indexes[position]
          candidate = nil

          while idx < pool.size
            football_player_id, normalized_name = pool[idx]
            idx += 1
            next if taken_in_room.include?(football_player_id)
            next if taken_normalized.include?(normalized_name)

            candidate = [ football_player_id, normalized_name ]
            break
          end

          raise "Insufficient #{position} players in seed" unless candidate

          position_indexes[position] = idx
          football_player_id, normalized_name = candidate
          taken_in_room << football_player_id
          taken_normalized << normalized_name
          pick_number += 1
          slot_key = slot_keys_by_position.fetch(position)[slot_indexes[position]]
          slot_indexes[position] += 1

          drafted_attrs << {
            room_id: room.id,
            room_player_id: room_player_id,
            football_player_id: football_player_id,
            formation_slot: slot_key,
            draft_round: 1,
            pick_number: pick_number,
            pick_position: 1,
            turn_number: pick_number,
            auto_picked: false,
            created_at: now,
            updated_at: now
          }
        end
      end
    end

    DraftedPlayer.insert_all(drafted_attrs)

    host = room.room_players.find_by!(is_host: true)
    guest = room.room_players.find_by!(name: "Guest")

    { room: room, host: host, guest: guest }
  end

  def self.position_player_pool
    refresh_position_player_pool! if @position_player_pool.nil? || position_player_pool_stale?
    @position_player_pool
  end

  def self.refresh_position_player_pool!
    @position_player_pool = FootballPlayer::POSITIONS.index_with do |position|
      FootballPlayer.where(position: position).order(:overall, :id).pluck(:id, :normalized_name)
    end
  end

  def self.position_player_pool_stale?
    sample_id = @position_player_pool.values.flat_map { |rows| rows.map(&:first) }.first
    sample_id.present? && !FootballPlayer.exists?(sample_id)
  end

  def self.reset_position_player_pool!
    @position_player_pool = nil
  end
end
