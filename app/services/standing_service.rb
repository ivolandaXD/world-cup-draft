class StandingService
  class << self
    def update_from_match!(match)
      return unless match.group_stage?
      return unless match.played?

      home = find_standing!(match.tournament_group, match.home_room_player)
      away = find_standing!(match.tournament_group, match.away_room_player)

      update_standing!(home, match.home_score, match.away_score)
      update_standing!(away, match.away_score, match.home_score)
    end

    def ranked_standings(tournament_group)
      tournament_group.standings.includes(:room_player).sort_by do |standing|
        [
          -standing.points,
          -standing.goal_difference,
          -standing.goals_for,
          -standing.room_player.team_overall,
          standing.room_player.team_name
        ]
      end
    end

    def qualified_players(tournament)
      tournament.tournament_groups.order(:name).flat_map do |group|
        ranked = ranked_standings(group)
        [ ranked[0].room_player, ranked[1].room_player ]
      end
    end

    private

    def find_standing!(group, room_player)
      Standing.find_by!(tournament_group: group, room_player: room_player)
    end

    def update_standing!(standing, goals_for, goals_against)
      standing.played += 1
      standing.goals_for += goals_for
      standing.goals_against += goals_against
      standing.goal_difference = standing.goals_for - standing.goals_against

      if goals_for > goals_against
        standing.wins += 1
        standing.points += 3
      elsif goals_for == goals_against
        standing.draws += 1
        standing.points += 1
      else
        standing.losses += 1
      end

      standing.save!
    end
  end
end
