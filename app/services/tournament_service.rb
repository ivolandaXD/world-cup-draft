class TournamentService
  GROUP_ROUND_PAIRINGS = {
    1 => [ [ 0, 1 ], [ 2, 3 ] ],
    2 => [ [ 0, 2 ], [ 1, 3 ] ],
    3 => [ [ 0, 3 ], [ 1, 2 ] ]
  }.freeze

  KNOCKOUT_BRACKET = [
    [ "A", 1, "B", 2 ],
    [ "C", 1, "D", 2 ],
    [ "E", 1, "F", 2 ],
    [ "G", 1, "H", 2 ],
    [ "B", 1, "A", 2 ],
    [ "D", 1, "C", 2 ],
    [ "F", 1, "E", 2 ],
    [ "H", 1, "G", 2 ]
  ].freeze

  STAGE_FLOW = {
    "group_round_1" => "group_round_2",
    "group_round_2" => "group_round_3",
    "group_round_3" => "round_of_16",
    "round_of_16" => "quarter_finals",
    "quarter_finals" => "semi_finals",
    "semi_finals" => "final",
    "final" => "completed"
  }.freeze

  class << self
    def create_for_room(room:)
      return ServiceResult.failure("Já existe um torneio para esta sala.") if room.tournament.present?
      return ServiceResult.failure("A sala ainda não concluiu o draft.") unless room.draft_completed?

      validation_error = validate_draft_rosters(room)
      return ServiceResult.failure(validation_error) if validation_error

      tournament = nil
      error = nil

      room.with_lock do
        room.reload
        error = "Já existe um torneio para esta sala." if room.tournament.present?
        error ||= "A sala ainda não concluiu o draft." unless room.draft_completed?
        error ||= validate_draft_rosters(room)
        next if error

        tournament = Tournament.create!(
          room: room,
          status: "active",
          current_stage: "group_round_1",
          started_at: Time.current
        )

        room.update!(status: :tournament)
        distribute_groups!(tournament, room)
        create_group_matches!(tournament)
        tournament.broadcast_tournament_updates
      end

      return ServiceResult.failure(error) if error

      ServiceResult.success(tournament.reload)
    rescue ActiveRecord::RecordInvalid => e
      ServiceResult.failure(e.record.errors.full_messages.to_sentence, record: e.record)
    end

    def advance!(tournament:)
      return ServiceResult.failure("O torneio já foi concluído.") if tournament.completed?

      room = tournament.room
      error = nil

      room.with_lock do
        tournament.reload
        room.reload
        return ServiceResult.failure("O torneio já foi concluído.") if tournament.completed?

        stage = tournament.current_stage
        matches = tournament.matches.for_stage(stage).unplayed.order(:id).to_a
        if matches.empty?
          error = "Não há partidas pendentes para esta etapa."
          next
        end

        matches.each do |match|
          result = MatchSimulationService.call(match: match)
          unless result.success?
            error = result.error
            break
          end
        end
        next if error

        complete_stage!(tournament, stage)
        tournament.broadcast_tournament_updates
      end

      return ServiceResult.failure(error) if error

      ServiceResult.success(tournament.reload)
    rescue ActiveRecord::RecordInvalid => e
      ServiceResult.failure(e.record.errors.full_messages.to_sentence, record: e.record)
    end

    def complete_stage!(tournament, stage)
      case stage
      when "group_round_3"
        create_round_of_16_matches!(tournament)
      when "round_of_16"
        create_knockout_round!(tournament, "quarter_finals", 4)
      when "quarter_finals"
        create_knockout_round!(tournament, "semi_finals", 2)
      when "semi_finals"
        create_knockout_round!(tournament, "final", 1)
      when "final"
        finalize_tournament!(tournament)
      end

      unless stage == "final"
        tournament.update!(current_stage: STAGE_FLOW.fetch(stage))
      end
    end

    def human_player_ids(room)
      room.human_players.pluck(:id)
    end

    def stage_label(stage)
      {
        "group_round_1" => "Rodada 1 — Fase de grupos",
        "group_round_2" => "Rodada 2 — Fase de grupos",
        "group_round_3" => "Rodada 3 — Fase de grupos",
        "round_of_16" => "Oitavas de final",
        "quarter_finals" => "Quartas de final",
        "semi_finals" => "Semifinal",
        "final" => "Final",
        "completed" => "Copa concluída"
      }.fetch(stage, stage)
    end

    private

    def validate_draft_rosters(room)
      return "A sala precisa de exatamente #{Room::FULL_TOURNAMENT_SIZE} participantes." unless room.room_players.count == Room::FULL_TOURNAMENT_SIZE

      room.room_players.includes(:drafted_players).each do |player|
        return "#{player.team_name} não possui 11 jogadores." unless player.drafted_players.count == 11
        return "#{player.team_name} não possui overall válido." unless player.team_overall.positive?
      end

      nil
    end

    def distribute_groups!(tournament, room)
      shuffled = room.room_players.order(:draft_position).to_a.shuffle

      Tournament::GROUP_NAMES.each_with_index do |name, index|
        group = tournament.tournament_groups.create!(name: name)
        shuffled[(index * 4)...(index * 4 + 4)].each do |room_player|
          group.group_memberships.create!(room_player: room_player)
          group.standings.create!(room_player: room_player)
        end
      end
    end

    def create_group_matches!(tournament)
      tournament.tournament_groups.find_each do |group|
        teams = group.ordered_members
        GROUP_ROUND_PAIRINGS.each do |round_number, pairings|
          pairings.each do |home_index, away_index|
            group.matches.create!(
              tournament: tournament,
              stage: "group_round_#{round_number}",
              round_number: round_number,
              home_room_player: teams[home_index],
              away_room_player: teams[away_index]
            )
          end
        end
      end
    end

    def create_round_of_16_matches!(tournament)
      groups_by_name = tournament.tournament_groups.index_by(&:name)

      KNOCKOUT_BRACKET.each_with_index do |(home_group, home_pos, away_group, away_pos), index|
        home_player = StandingService.ranked_standings(groups_by_name.fetch(home_group))[home_pos - 1].room_player
        away_player = StandingService.ranked_standings(groups_by_name.fetch(away_group))[away_pos - 1].room_player

        tournament.matches.create!(
          stage: "round_of_16",
          round_number: 1,
          bracket_position: index + 1,
          home_room_player: home_player,
          away_room_player: away_player
        )
      end
    end

    def create_knockout_round!(tournament, stage, match_count)
      previous_stage = previous_knockout_stage(stage)
      winners = tournament.matches.for_stage(previous_stage).played.order(:bracket_position, :id).map(&:winner_room_player)

      match_count.times do |index|
        home = winners[index * 2]
        away = winners[(index * 2) + 1]

        tournament.matches.create!(
          stage: stage,
          round_number: 1,
          bracket_position: index + 1,
          home_room_player: home,
          away_room_player: away
        )
      end
    end

    def previous_knockout_stage(stage)
      {
        "quarter_finals" => "round_of_16",
        "semi_finals" => "quarter_finals",
        "final" => "semi_finals"
      }.fetch(stage)
    end

    def finalize_tournament!(tournament)
      final = tournament.matches.for_stage("final").played.first
      champion = final.winner_room_player
      runner_up = [ final.home_room_player, final.away_room_player ].find { |player| player.id != champion.id }

      tournament.update!(
        status: "completed",
        current_stage: "completed",
        champion_room_player: champion,
        runner_up_room_player: runner_up,
        completed_at: Time.current
      )

      tournament.room.update!(status: :tournament_completed)
      ShareResultService.ensure_public_slug!(tournament.reload)
    end
  end
end
