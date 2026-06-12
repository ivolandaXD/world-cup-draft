class CampaignService
  RevealPayload = Data.define(
    :match,
    :stage_completed,
    :completed_stage,
    :group_snapshots,
    :tournament_completed
  )

  class << self
    def reveal_next!(tournament:)
      return ServiceResult.failure("O torneio já foi concluído.") if tournament.completed?

      room = tournament.room
      payload = nil
      error = nil

      room.with_lock do
        tournament.reload
        return ServiceResult.failure("O torneio já foi concluído.") if tournament.completed?

        stage = tournament.current_stage
        simulate_bot_only_matches!(tournament, stage)

        match = next_human_match(tournament, stage)
        if match.nil?
          if stage_matches_pending?(tournament, stage)
            error = "Não há partidas de jogadores humanos nesta etapa."
            next
          end

          completed_stage = stage
          complete_stage!(tournament, stage)
          payload = build_payload(
            tournament: tournament,
            match: nil,
            stage_completed: true,
            completed_stage: completed_stage
          )
          next
        end

        result = MatchSimulationService.call(match: match)
        unless result.success?
          error = result.error
          next
        end

        match = result.record
        stage_completed = !stage_matches_pending?(tournament, stage)
        completed_stage = stage if stage_completed

        if stage_completed
          complete_stage!(tournament, stage)
        end

        payload = build_payload(
          tournament: tournament,
          match: match,
          stage_completed: stage_completed,
          completed_stage: completed_stage
        )
      end

      return ServiceResult.failure(error) if error

      tournament.broadcast_campaign_updates(payload)
      ServiceResult.success(payload)
    rescue ActiveRecord::RecordInvalid => e
      ServiceResult.failure(e.record.errors.full_messages.to_sentence, record: e.record)
    end

    def next_human_match(tournament, stage = tournament.current_stage)
      human_ids = TournamentService.human_player_ids(tournament.room)
      return nil if human_ids.empty?

      tournament.matches.for_stage(stage).unplayed
        .where("home_room_player_id IN (:ids) OR away_room_player_id IN (:ids)", ids: human_ids)
        .order(:tournament_group_id, :id)
        .first
    end

    def all_group_snapshots(tournament)
      tournament.tournament_groups.order(:name).map do |group|
        {
          group: group,
          standings: StandingService.ranked_standings(group)
        }
      end
    end

    def human_group_snapshots(tournament)
      tournament.room.human_players.includes(tournament_groups: :standings).map do |room_player|
        group = room_player.tournament_groups.first
        next unless group

        {
          room_player: room_player,
          group: group,
          standings: StandingService.ranked_standings(group)
        }
      end.compact
    end

    def human_matches_played(tournament)
      visible_matches_played(tournament)
    end

    def visible_matches_played(tournament)
      human_ids = TournamentService.human_player_ids(tournament.room)
      return Match.none if human_ids.empty?

      tournament.matches.played
        .where("home_room_player_id IN (:ids) OR away_room_player_id IN (:ids)", ids: human_ids)
        .includes(:match_events, :home_room_player, :away_room_player, :tournament_group)
        .order(:played_at, :id)
    end

    def match_fixture_label(match)
      "#{match.home_room_player.team_name} vs #{match.away_room_player.team_name}"
    end

    def match_scoreline(match)
      "#{match.home_score} - #{match.away_score}"
    end

    def match_perspective(match, room_player)
      home = match.home_room_player
      away = match.away_room_player
      mine = [ home.id, away.id ].include?(room_player.id)
      is_home = home.id == room_player.id
      opponent = is_home ? away : home

      my_score = is_home ? match.home_score : match.away_score
      opp_score = is_home ? match.away_score : match.home_score

      {
        mine: mine,
        is_home: is_home,
        opponent: opponent,
        my_score: my_score,
        opponent_score: opp_score,
        scoreline: "#{my_score} - #{opp_score}",
        neutral_scoreline: "#{match.home_score} - #{match.away_score}"
      }
    end

    def match_header_label(match)
      if match.group_stage?
        "Grupos"
      else
        TournamentService.stage_label(match.stage).split("—").first.strip
      end
    end

    def reveal_button_label(tournament)
      human_ids = TournamentService.human_player_ids(tournament.room)
      played_human = tournament.matches.played
        .where("home_room_player_id IN (:ids) OR away_room_player_id IN (:ids)", ids: human_ids)
        .count

      played_human.zero? ? "Revelar 1º jogo →" : "Revelar próximo jogo →"
    end

    private

    def simulate_bot_only_matches!(tournament, stage)
      human_ids = TournamentService.human_player_ids(tournament.room).to_set

      tournament.matches.for_stage(stage).unplayed.order(:id).each do |match|
        next if human_ids.include?(match.home_room_player_id)
        next if human_ids.include?(match.away_room_player_id)

        MatchSimulationService.call(match: match)
      end
    end

    def stage_matches_pending?(tournament, stage)
      tournament.matches.for_stage(stage).unplayed.exists?
    end

    def complete_stage!(tournament, stage)
      TournamentService.complete_stage!(tournament, stage)
    end

    def build_payload(tournament:, match:, stage_completed:, completed_stage:)
      tournament.reload

      RevealPayload.new(
        match: match,
        stage_completed: stage_completed,
        completed_stage: completed_stage,
        group_snapshots: group_snapshots_for(tournament, completed_stage),
        tournament_completed: tournament.completed?
      )
    end

    def group_snapshots_for(tournament, completed_stage = nil)
      stage = tournament.current_stage
      return all_group_snapshots(tournament) if stage.start_with?("group_")
      return all_group_snapshots(tournament) if completed_stage.to_s.start_with?("group_")

      []
    end
  end
end
