class DraftService
  BOT_PICK_MAX_SECONDS = 2

  BOT_TEAM_NAMES = [
    "MEGALOTEAM", "PEKEKATEAM", "XTTZTEAM", "FAFATEAM",
    "BIGNICSTEAM", "BISFERATUSTEAM", "CLEDENIRTEAM", "JURANTEAM",
    "MAONOPITOTEAM", "PEGAOBITEAM", "SNIPERTEAM", "MAMATEAM",
    "TANOTETOTEAM", "COWBOYTEAM", "REIDABALATEAM", "REIDOPOTEAM",
    "GREENTEAM", "CAIXADAGUATEAM", "CALVOTEAM", "LOBILTEAM",
    "BANHETATEAM", "RATOCALOREIROTEAM", "RATOVITIBISTATEAM",
    "SARDATEAM", "RODLEKTEAM", "LEKLEKTEAM", "LINOTEAM",
    "MISTERINOTEAM", "VOIDAOTEAM", "GUIBRANCOTEAM", "TICTICTEAM",
    "DINHEIROTEAM", "REIDOMATOTEAM", "SOCAONACOSTELATEAM"
  ].freeze

  class << self
    def start_draft(room:, current_room_player:)
      return ServiceResult.failure("Apenas o criador da sala pode iniciar o draft.") unless current_room_player&.is_host?
      return ServiceResult.failure("A sala não está pronta para o draft.") unless room.ready_for_draft?
      return ServiceResult.failure("Todos os humanos devem escolher formação.") unless room.all_humans_selected_formation?

      room.with_lock do
        room.reload
        return ServiceResult.failure("A sala não está pronta para o draft.") unless room.ready_for_draft?

        create_bots!(room)
        assign_bot_formations!(room)
        assign_draft_positions!(room)

        first_picker = picker_for_turn(room, 1)
        now = Time.current
        pick_seconds = pick_window_seconds(first_picker, room)

        room.update!(
          status: :drafting,
          current_draft_round: 1,
          current_pick_number: 1,
          current_room_player_id: first_picker.id,
          draft_started_at: now,
          draft_completed_at: nil,
          current_pick_started_at: now,
          current_pick_expires_at: now + pick_seconds.seconds
        )

        schedule_turn_jobs(room, 1)
      end

      room.reload
      room.broadcast_draft_turn_change(next_picker: picker_for_turn(room, 1))

      ServiceResult.success(room.reload)
    rescue ActiveRecord::RecordInvalid => e
      ServiceResult.failure(e.record.errors.full_messages.to_sentence, record: e.record)
    end

    def current_picker(room)
      return nil unless room.drafting? && room.current_pick_number.present?

      picker_for_turn(room, room.current_pick_number)
    end

    def current_round(room)
      turn_to_round(room.current_pick_number || 1)
    end

    def players_per_turn(round)
      round == 6 ? 1 : 2
    end

    def turn_to_round(turn_number)
      ((turn_number - 1) / Room::TOURNAMENT_SIZE) + 1
    end

    def draft_order_for_round(room, round)
      players = room.room_players.order(:draft_position).to_a
      round.odd? ? players : players.reverse
    end

    def picker_for_turn(room, turn_number)
      round = turn_to_round(turn_number)
      position_in_round = ((turn_number - 1) % Room::TOURNAMENT_SIZE) + 1
      draft_position = round.odd? ? position_in_round : (Room::TOURNAMENT_SIZE + 1 - position_in_round)
      room.room_players.find_by!(draft_position: draft_position)
    end

    def taken_normalized_names_in_room(room)
      DraftedPlayer.where(room_id: room.id)
        .joins(:football_player)
        .distinct
        .pluck("football_players.normalized_name")
    end

    def available_players_for(room_player:, limit: 10)
      room = room_player.room
      taken_in_room = DraftedPlayer.where(room_id: room.id).select(:football_player_id)
      taken_normalized = taken_normalized_names_in_room(room)
      remaining = FormationService.remaining_positions(room_player)
      needed_positions = remaining.select { |_, count| count.positive? }.keys
      return [] if needed_positions.empty?

      candidates = FootballPlayer.where(position: needed_positions)
        .where.not(id: taken_in_room)
        .where.not(normalized_name: taken_normalized)
        .order(Arel.sql("RANDOM()"))

      unique_candidates_by_normalized_name(candidates, limit)
    end

    def process_turn_timeout(room:, expected_turn_number:)
      room.reload
      return ServiceResult.failure("O draft não está em andamento.") unless room.drafting?
      return ServiceResult.failure("Turno inválido.") unless room.current_pick_number == expected_turn_number
      return ServiceResult.failure("Turno já concluído.") if turn_completed?(room)

      picker = current_picker(room)
      unless picker&.bot?
        if room.current_pick_expires_at.present? && room.current_pick_expires_at > Time.current + 2.seconds
          return ServiceResult.failure("Tempo ainda não encerrou.")
        end
      end

      auto_pick_current_turn(room: room)
    end

    def pick_players(room:, room_player:, football_player_ids: nil, picks: nil, auto_picked: false)
      return ServiceResult.failure("O draft não está em andamento.") unless room.drafting?

      broadcast_event = nil

      room.with_lock do
        room.reload
        return ServiceResult.failure("O draft não está em andamento.") unless room.drafting?
        return ServiceResult.failure("Não é a sua vez.") unless room.current_room_player_id == room_player.id
        return ServiceResult.failure("Turno já concluído.") if turn_completed?(room)

        unless auto_picked
          return ServiceResult.failure("Apenas humanos podem escolher manualmente.") unless room_player.human?
        end

        turn_number = room.current_pick_number
        round = turn_to_round(turn_number)
        expected_count = players_per_turn(round)

        normalized_picks = normalize_picks(picks, football_player_ids)
        return ServiceResult.failure("Selecione exatamente #{expected_count} jogador(es).") if normalized_picks.size != expected_count

        players = FootballPlayer.where(id: normalized_picks.map { |p| p[:football_player_id] })
        return ServiceResult.failure("Jogadores inválidos.") if players.size != expected_count

        players_by_id = players.index_by(&:id)
        ordered_players = normalized_picks.map { |p| players_by_id[p[:football_player_id].to_i] }

        unless players_eligible_for_turn?(room_player, ordered_players, room)
          return ServiceResult.failure("Um ou mais jogadores não são elegíveis para esta escolha.")
        end

        assignments = build_slot_assignments(
          room_player: room_player,
          players: ordered_players,
          slot_keys: normalized_picks.pluck(:formation_slot),
          auto_picked: auto_picked,
          random_slots: auto_picked && normalized_picks.all? { |pick| pick[:formation_slot].blank? }
        )
        return ServiceResult.failure("Posições inválidas ou indisponíveis.") unless assignments

        create_drafted_players!(
          room: room,
          room_player: room_player,
          assignments: assignments,
          turn_number: turn_number,
          round: round,
          auto_picked: auto_picked
        )

        broadcast_event = advance_turn!(room)
      end

      room.reload
      publish_draft_update!(room, broadcast_event) if broadcast_event

      ServiceResult.success(room)
    rescue ActiveRecord::RecordInvalid => e
      ServiceResult.failure(e.record.errors.full_messages.to_sentence, record: e.record)
    end

    def auto_pick_current_turn(room:)
      return ServiceResult.failure("O draft não está em andamento.") unless room.drafting?

      picker = current_picker(room)
      return ServiceResult.failure("Nenhum jogador na vez.") unless picker
      return ServiceResult.failure("Turno já concluído.") if turn_completed?(room)

      round = turn_to_round(room.current_pick_number)
      count = players_per_turn(round)
      players = AutoPickService.call(room_player: picker, count: count, from_available_pool: true)
      return ServiceResult.failure("Não há jogadores elegíveis suficientes.") if players.size < count

      pick_players(
        room: room,
        room_player: picker,
        football_player_ids: players.map(&:id),
        auto_picked: true
      )
    end

    def advance_turn!(room)
      if draft_finished?(room)
        room.update!(
          status: :draft_completed,
          draft_completed_at: Time.current,
          current_room_player_id: nil,
          current_pick_started_at: nil,
          current_pick_expires_at: nil
        )
        return :draft_completed
      end

      next_turn = room.current_pick_number + 1
      next_picker = picker_for_turn(room, next_turn)
      now = Time.current
      pick_seconds = pick_window_seconds(next_picker, room)

      room.update!(
        current_pick_number: next_turn,
        current_draft_round: turn_to_round(next_turn),
        current_room_player_id: next_picker.id,
        current_pick_started_at: now,
        current_pick_expires_at: now + pick_seconds.seconds
      )

      schedule_turn_jobs(room, next_turn)
      next_picker
    end

    def publish_draft_update!(room, event)
      case event
      when :draft_completed
        room.broadcast_draft_updates
      when RoomPlayer
        room.broadcast_draft_turn_change(next_picker: event)
      end
    end

    def pick_window_seconds(picker, room)
      picker&.bot? ? BOT_PICK_MAX_SECONDS : room.pick_time_seconds
    end

    def turn_completed?(room)
      picker = picker_for_turn(room, room.current_pick_number)
      DraftedPlayer.exists?(room_id: room.id, turn_number: room.current_pick_number, room_player_id: picker.id)
    end

    def draft_finished?(room)
      room.room_players.all? { |rp| rp.drafted_players.count == 11 }
    end

    def players_eligible_for_turn?(room_player, players, room)
      taken_normalized = taken_normalized_names_in_room(room)
      remaining = FormationService.remaining_positions(room_player)
      taken_in_room = DraftedPlayer.where(room_id: room.id).pluck(:football_player_id)

      players.each do |player|
        return false if taken_in_room.include?(player.id)
        return false if taken_normalized.include?(player.normalized_name)
        return false unless remaining.fetch(player.position, 0).positive?

        taken_normalized << player.normalized_name
        remaining[player.position] -= 1
      end

      true
    end

    def unique_candidates_by_normalized_name(candidates, limit)
      seen = {}
      candidates.each do |player|
        next if seen.key?(player.normalized_name)

        seen[player.normalized_name] = player
        break if seen.size >= limit
      end
      seen.values
    end

    private

    def create_bots!(room)
      bots_to_create = Room::TOURNAMENT_SIZE - room.room_players.count
      return if bots_to_create <= 0

      bots_to_create.times do |index|
        room.room_players.create!(
          name: "Bot #{index + 1}",
          team_name: BOT_TEAM_NAMES[index % BOT_TEAM_NAMES.size],
          kind: :bot,
          is_host: false
        )
      end
    end

    def assign_bot_formations!(room)
      formations = FormationService.available_formations.keys
      room.room_players.bot.find_each do |bot|
        next if bot.formation.present?

        bot.update!(formation: formations.sample)
      end
    end

    def assign_draft_positions!(room)
      room.room_players.order(:created_at, :id).each_with_index do |player, index|
        player.update!(draft_position: index + 1)
      end
    end

    def create_drafted_players!(room:, room_player:, assignments:, turn_number:, round:, auto_picked:)
      assignments.each_with_index do |assignment, index|
        pick_number = next_global_pick_number(room)
        DraftedPlayer.create!(
          room: room,
          room_player: room_player,
          football_player: assignment[:football_player],
          formation_slot: assignment[:formation_slot],
          draft_round: round,
          pick_number: pick_number,
          pick_position: index + 1,
          turn_number: turn_number,
          auto_picked: auto_picked
        )
      end
    end

    def normalize_picks(picks, football_player_ids)
      if picks.present?
        Array(picks).map do |pick|
          {
            football_player_id: pick[:football_player_id] || pick["football_player_id"],
            formation_slot: pick[:formation_slot] || pick["formation_slot"]
          }
        end
      else
        Array(football_player_ids).map { |id| { football_player_id: id, formation_slot: nil } }
      end
    end

    def build_slot_assignments(room_player:, players:, slot_keys:, auto_picked:, random_slots:)
        if slot_keys.all?(&:blank?)
        return FormationLayoutService.assign_slots(room_player, players, random: random_slots)
        end

      return nil if slot_keys.any?(&:blank?)
      return nil if slot_keys.uniq.size != slot_keys.size

      players.each_with_index do |player, index|
        slot_key = slot_keys[index]
        return nil unless FormationLayoutService.slot_accepts_player?(room_player.formation, slot_key, player)
        return nil if FormationLayoutService.occupied_slot_keys(room_player).include?(slot_key)
      end

      players.map.with_index do |player, index|
        { football_player: player, formation_slot: slot_keys[index] }
      end
    end

    def next_global_pick_number(room)
      (DraftedPlayer.where(room_id: room.id).maximum(:pick_number) || 0) + 1
    end

    def schedule_turn_jobs(room, turn_number)
      picker = picker_for_turn(room, turn_number)
      timeout = pick_window_seconds(picker, room)

      PickTimeoutJob.set(wait: timeout.seconds).perform_later(room.id, turn_number)

      return unless picker.bot?

      BotPickJob.set(wait: rand(1..BOT_PICK_MAX_SECONDS).seconds).perform_later(room.id, turn_number)
    end
  end
end
