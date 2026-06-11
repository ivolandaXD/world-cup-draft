class DraftService
  BOT_TEAM_NAMES = [
    "Brasil Legends", "Argentina Classics", "France Icons", "Germany Heroes",
    "Italy Masters", "Netherlands Stars", "Spain Tiki-Taka", "Portugal Icons",
    "Uruguay Garra", "England Lions", "Mexico Azteca", "USA Stars",
    "Croatia Checkers", "Belgium Golden", "Colombia Cafeteros", "Chile Roja",
    "Japan Samurai", "South Korea Tigers", "Morocco Atlas", "Senegal Lions",
    "Cameroon Indomitable", "Ghana Black Stars", "Nigeria Super Eagles",
    "Poland Eagles", "Sweden Vikings", "Switzerland Alps", "Denmark Dynamite",
    "Serbia Eagles", "Australia Socceroos", "Costa Rica Ticos", "Ecuador La Tri",
    "Peru Inca"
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

        room.update!(
          status: :drafting,
          current_draft_round: 1,
          current_pick_number: 1,
          current_room_player_id: first_picker.id,
          draft_started_at: now,
          draft_completed_at: nil,
          current_pick_started_at: now,
          current_pick_expires_at: now + room.pick_time_seconds.seconds
        )

        schedule_turn_jobs(room, 1)
        room.broadcast_draft_updates
      end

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

    def available_players_for(room_player:, limit: 10)
      room = room_player.room
      taken_in_room = DraftedPlayer.where(room_id: room.id).select(:football_player_id)
      taken_normalized = room_player.drafted_players.joins(:football_player).pluck("football_players.normalized_name")
      remaining = FormationService.remaining_positions(room_player)
      needed_positions = remaining.select { |_, count| count.positive? }.keys
      return FootballPlayer.none if needed_positions.empty?

      FootballPlayer.where(position: needed_positions)
        .where.not(id: taken_in_room)
        .where.not(normalized_name: taken_normalized)
        .order(overall: :desc, name: :asc)
        .limit(limit)
    end

    def pick_players(room:, room_player:, football_player_ids:, auto_picked: false)
      return ServiceResult.failure("O draft não está em andamento.") unless room.drafting?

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
        ids = Array(football_player_ids).map(&:to_i).uniq

        return ServiceResult.failure("Selecione exatamente #{expected_count} jogador(es).") if ids.size != expected_count

        players = FootballPlayer.where(id: ids)
        return ServiceResult.failure("Jogadores inválidos.") if players.size != ids.size

        unless players_eligible_for_turn?(room_player, players, room)
          return ServiceResult.failure("Um ou mais jogadores não são elegíveis para esta escolha.")
        end

        create_drafted_players!(
          room: room,
          room_player: room_player,
          football_players: players,
          turn_number: turn_number,
          round: round,
          auto_picked: auto_picked
        )

        advance_turn!(room)
        room.broadcast_draft_updates(current_room_player: room_player)
      end

      ServiceResult.success(room.reload)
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
      players = AutoPickService.call(room_player: picker, count: count)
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
        room.broadcast_draft_updates
        return
      end

      next_turn = room.current_pick_number + 1
      next_picker = picker_for_turn(room, next_turn)
      now = Time.current

      room.update!(
        current_pick_number: next_turn,
        current_draft_round: turn_to_round(next_turn),
        current_room_player_id: next_picker.id,
        current_pick_started_at: now,
        current_pick_expires_at: now + room.pick_time_seconds.seconds
      )

      schedule_turn_jobs(room, next_turn)
    end

    def turn_completed?(room)
      picker = picker_for_turn(room, room.current_pick_number)
      DraftedPlayer.exists?(room_id: room.id, turn_number: room.current_pick_number, room_player_id: picker.id)
    end

    def draft_finished?(room)
      room.room_players.all? { |rp| rp.drafted_players.count == 11 }
    end

    def players_eligible_for_turn?(room_player, players, room)
      taken_normalized = room_player.drafted_players.joins(:football_player).pluck("football_players.normalized_name")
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

    def create_drafted_players!(room:, room_player:, football_players:, turn_number:, round:, auto_picked:)
      football_players.each_with_index do |player, index|
        pick_number = next_global_pick_number(room)
        DraftedPlayer.create!(
          room: room,
          room_player: room_player,
          football_player: player,
          draft_round: round,
          pick_number: pick_number,
          pick_position: index + 1,
          turn_number: turn_number,
          auto_picked: auto_picked
        )
      end
    end

    def next_global_pick_number(room)
      (DraftedPlayer.where(room_id: room.id).maximum(:pick_number) || 0) + 1
    end

    def schedule_turn_jobs(room, turn_number)
      PickTimeoutJob.set(wait: room.pick_time_seconds.seconds).perform_later(room.id, turn_number)

      picker = picker_for_turn(room, turn_number)
      return unless picker.bot?

      BotPickJob.set(wait: rand(1..3).seconds).perform_later(room.id, turn_number)
    end
  end
end
