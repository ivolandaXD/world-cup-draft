class StatisticsService
  RANK_GROUPS = {
    champion: { position: 1, label: "Campeão" },
    runner_up: { position: 2, label: "Vice-campeão" },
    semi_finals: { position: 3, label: "Semifinal" },
    quarter_finals: { position: 5, label: "Quartas de final" },
    round_of_16: { position: 9, label: "Oitavas de final" },
    group_stage: { position: 17, label: "Fase de grupos" }
  }.freeze

  KNOCKOUT_STAGE_ORDER = %w[final semi_finals quarter_finals round_of_16].freeze

  class << self
    def top_scorers(tournament:, limit: 10)
      goal_events(tournament)
        .group_by { |event| [ event.football_player_id, event.room_player_id ] }
        .map do |(_player_id, _room_player_id), events|
          event = events.first
          {
            football_player: event.football_player,
            room_player: event.room_player,
            goals: events.size
          }
        end
        .sort_by do |entry|
          [ -entry[:goals], -entry[:football_player].overall, entry[:football_player].name ]
        end
        .first(limit)
    end

    def top_scorer(tournament:)
      top_scorers(tournament: tournament, limit: 1).first
    end

    def best_player(tournament:)
      goal_counts = goal_count_index(tournament)
      champion_id = tournament.champion_room_player_id
      runner_up_id = tournament.runner_up_room_player_id

      candidates = tournament.room.room_players.flat_map do |room_player|
        room_player.drafted_players.includes(:football_player).map do |draft|
          football_player = draft.football_player
          goals = goal_counts[[ football_player.id, room_player.id ]] || 0
          score = football_player.overall + (goals * 2.5)
          score += 4 if room_player.id == champion_id
          score += 2 if room_player.id == runner_up_id

          {
            football_player: football_player,
            room_player: room_player,
            goals: goals,
            score: score.round(1)
          }
        end
      end

      candidates.max_by do |entry|
        [ -entry[:score], -entry[:goals], -entry[:football_player].overall, entry[:football_player].name ]
      end
    end

    def team_campaign(tournament:, room_player:)
      matches = tournament.matches.played
        .where("home_room_player_id = :id OR away_room_player_id = :id", id: room_player.id)
        .order(:played_at, :id)

      stats = { played: 0, wins: 0, draws: 0, losses: 0, goals_for: 0, goals_against: 0, matches: [] }

      matches.each do |match|
        home = match.home_room_player_id == room_player.id
        scored = home ? match.home_score : match.away_score
        conceded = home ? match.away_score : match.home_score

        stats[:played] += 1
        stats[:goals_for] += scored
        stats[:goals_against] += conceded

        result = match_result_for(room_player, match, scored, conceded)
        stats[:result_key] = result
        stats[:wins] += 1 if result == :win
        stats[:draws] += 1 if result == :draw
        stats[:losses] += 1 if result == :loss

        stats[:matches] << {
          match: match,
          label: match_label(match),
          scoreline: "#{match.home_room_player.team_name} #{match.home_score} x #{match.away_score} #{match.away_room_player.team_name}",
          result: result
        }
      end

      stats[:goal_difference] = stats[:goals_for] - stats[:goals_against]
      stats[:win_percentage] = stats[:played].positive? ? ((stats[:wins] * 3 + stats[:draws]) / (stats[:played] * 3.0) * 100).round(1) : 0.0
      stats
    end

    def champion_campaign(tournament:)
      team_campaign(tournament: tournament, room_player: tournament.champion_room_player)
    end

    def final_match(tournament:)
      tournament.matches.for_stage("final").played.first
    end

    def final_ranking(tournament:)
      players = tournament.room.room_players.includes(:drafted_players)
      grouped = players.map do |room_player|
        {
          room_player: room_player,
          group: elimination_group(tournament, room_player),
          campaign: team_campaign(tournament: tournament, room_player: room_player)
        }
      end

      grouped.sort_by do |entry|
        group = entry[:group]
        campaign = entry[:campaign]
        [
          RANK_GROUPS.fetch(group)[:position],
          -campaign[:wins],
          -campaign[:goal_difference],
          -campaign[:goals_for],
          -entry[:room_player].team_overall,
          entry[:room_player].team_name
        ]
      end
    end

    def result_payload(tournament:)
      champion = tournament.champion_room_player
      {
        tournament: tournament,
        room: tournament.room,
        champion: champion,
        runner_up: tournament.runner_up_room_player,
        final_match: final_match(tournament: tournament),
        champion_roster: champion_roster(champion),
        champion_overall: champion.team_overall,
        champion_campaign: champion_campaign(tournament: tournament),
        top_scorers: top_scorers(tournament: tournament, limit: 10),
        top_scorer: top_scorer(tournament: tournament),
        best_player: best_player(tournament: tournament),
        final_ranking: final_ranking(tournament: tournament)
      }
    end

    private

    def goal_events(tournament)
      MatchEvent.joins(match: :tournament)
        .includes(:football_player, :room_player)
        .where(tournaments: { id: tournament.id }, event_type: "goal")
    end

    def goal_count_index(tournament)
      goal_events(tournament).each_with_object(Hash.new(0)) do |event, counts|
        counts[[ event.football_player_id, event.room_player_id ]] += 1
      end
    end

    def champion_roster(champion)
      FootballPlayer::POSITIONS.index_with do |position|
        champion.drafted_players.joins(:football_player)
          .where(football_players: { position: position })
          .includes(:football_player)
          .map(&:football_player)
      end
    end

    def match_result_for(room_player, match, scored, conceded)
      if match.knockout?
        return :win if match.winner_room_player_id == room_player.id

        :loss
      elsif scored > conceded
        :win
      elsif scored == conceded
        :draw
      else
        :loss
      end
    end

    def match_label(match)
      stage_name = TournamentService.stage_label(match.stage)
      if match.group_stage?
        "#{stage_name} — Grupo #{match.tournament_group.name}"
      else
        stage_name
      end
    end

    def elimination_group(tournament, room_player)
      return :champion if tournament.champion_room_player_id == room_player.id
      return :runner_up if tournament.runner_up_room_player_id == room_player.id

      KNOCKOUT_STAGE_ORDER.each do |stage|
        lost = tournament.matches.for_stage(stage).played.find do |match|
          participates?(match, room_player) && match.winner_room_player_id != room_player.id
        end
        return stage.to_sym if lost
      end

      :group_stage
    end

    def participates?(match, room_player)
      match.home_room_player_id == room_player.id || match.away_room_player_id == room_player.id
    end
  end
end
