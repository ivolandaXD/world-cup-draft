class MatchSimulationService
  POSITION_WEIGHTS = {
    "ATT" => 1.5,
    "MID" => 1.1,
    "DEF" => 0.5,
    "GK" => 0.05
  }.freeze

  class << self
    def call(match:)
      return ServiceResult.failure("Partida já foi simulada.") if match.played?

      home_strength = effective_strength(match.home_room_player)
      away_strength = effective_strength(match.away_room_player)
      allow_draw = match.group_stage?

      home_score, away_score = generate_scores(
        home_strength: home_strength,
        away_strength: away_strength,
        allow_draw: allow_draw
      )

      winner = resolve_winner(
        match: match,
        home_score: home_score,
        away_score: away_score,
        home_strength: home_strength,
        away_strength: away_strength
      )

      ActiveRecord::Base.transaction do
        match.update!(
          home_score: home_score,
          away_score: away_score,
          winner_room_player: winner,
          played_at: Time.current
        )

        create_goal_events!(match, match.home_room_player, home_score)
        create_goal_events!(match, match.away_room_player, away_score)
        StandingService.update_from_match!(match) if match.group_stage?
      end

      ServiceResult.success(match.reload)
    rescue ActiveRecord::RecordInvalid => e
      ServiceResult.failure(e.record.errors.full_messages.to_sentence, record: e.record)
    end

    def effective_strength(room_player)
      room_player.team_overall * rand(0.90..1.10)
    end

    private

    def generate_scores(home_strength:, away_strength:, allow_draw:)
      home_expected = (home_strength / 22.0) + 0.15
      away_expected = away_strength / 22.0

      home_score = random_goals(home_expected)
      away_score = random_goals(away_expected)

      if !allow_draw && home_score == away_score
        if home_strength >= away_strength
          home_score += 1
        else
          away_score += 1
        end
      end

      [ home_score, away_score ]
    end

    def random_goals(expected)
      goals = 0
      6.times do
        goals += 1 if rand < expected.clamp(0.05, 0.75)
      end
      goals.clamp(0, 5)
    end

    def resolve_winner(match:, home_score:, away_score:, home_strength:, away_strength:)
      return nil if match.group_stage?

      if home_score > away_score
        match.home_room_player
      elsif away_score > home_score
        match.away_room_player
      elsif home_strength >= away_strength
        match.home_room_player
      else
        match.away_room_player
      end
    end

    def create_goal_events!(match, room_player, goals_count)
      return if goals_count.zero?

      roster = room_player.drafted_players.includes(:football_player).map(&:football_player)
      minutes = (1..90).to_a.sample(goals_count).sort

      goals_count.times do |index|
        scorer = weighted_scorer(roster)
        MatchEvent.create!(
          match: match,
          room_player: room_player,
          football_player: scorer,
          minute: minutes[index],
          event_type: "goal"
        )
      end
    end

    def weighted_scorer(roster)
      weights = roster.map do |player|
        player.overall * POSITION_WEIGHTS.fetch(player.position, 1.0)
      end
      total = weights.sum
      pick = rand * total
      cumulative = 0.0

      roster.each_with_index do |player, index|
        cumulative += weights[index]
        return player if pick <= cumulative
      end

      roster.first
    end
  end
end
