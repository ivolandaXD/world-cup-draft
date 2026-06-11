class AutoPickService
  class << self
    def call(room_player:, count:, random: false, from_available_pool: false)
      return pick_from_available_pool(room_player:, count:) if from_available_pool

      selected = []
      taken_normalized = DraftService.taken_normalized_names_in_room(room_player.room)
      remaining = FormationService.remaining_positions(room_player)
      taken_in_room = DraftedPlayer.where(room_id: room_player.room_id).select(:football_player_id)

      count.times do
        needed_positions = remaining.select { |_, value| value.positive? }.keys
        break if needed_positions.empty?

        candidate = next_candidate(
          needed_positions: needed_positions,
          taken_in_room: taken_in_room,
          taken_normalized: taken_normalized,
          random: random
        )
        break unless candidate

        selected << candidate
        taken_normalized << candidate.normalized_name
        remaining[candidate.position] -= 1
      end

      selected
    end

    def pick_from_available_pool(room_player:, count:)
      pool = DraftService.available_players_for(room_player: room_player, limit: 10).shuffle
      remaining = FormationService.remaining_positions(room_player)
      selected = []

      pool.each do |player|
        break if selected.size >= count
        next unless remaining.fetch(player.position, 0).positive?

        selected << player
        remaining[player.position] -= 1
      end

      selected
    end

    def next_candidate(needed_positions:, taken_in_room:, taken_normalized:, random:)
      scope = FootballPlayer.where(position: needed_positions)
        .where.not(id: taken_in_room)
        .where.not(normalized_name: taken_normalized)

      if random
        scope.order(Arel.sql("RANDOM()")).first
      else
        scope.order(overall: :desc, name: :asc).first
      end
    end
  end
end
