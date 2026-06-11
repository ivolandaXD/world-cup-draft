require "test_helper"

class StandingServiceTest < ActiveSupport::TestCase
  setup do
    data = create_draft_completed_room!
    @room = data[:room]
    @tournament = TournamentService.create_for_room(room: @room).record
    @group = @tournament.tournament_groups.first
    @match = @group.matches.for_stage("group_round_1").first
  end

  test "win awards three points" do
    simulate_with_score(@match, 2, 0)
    home = standing_for(@match.home_room_player)
    away = standing_for(@match.away_room_player)

    assert_equal 3, home.points
    assert_equal 1, home.wins
    assert_equal 0, away.points
    assert_equal 1, away.losses
  end

  test "draw awards one point each" do
    simulate_with_score(@match, 1, 1)
    home = standing_for(@match.home_room_player)
    away = standing_for(@match.away_room_player)

    assert_equal 1, home.points
    assert_equal 1, away.points
    assert_equal 1, home.draws
    assert_equal 1, away.draws
  end

  test "updates goals and goal difference" do
    simulate_with_score(@match, 3, 1)
    home = standing_for(@match.home_room_player)
    away = standing_for(@match.away_room_player)

    assert_equal 3, home.goals_for
    assert_equal 1, home.goals_against
    assert_equal 2, home.goal_difference
    assert_equal 1, away.goals_for
    assert_equal 3, away.goals_against
    assert_equal(-2, away.goal_difference)
  end

  test "ranks by points then goal difference then goals for" do
    match_a = @group.matches.for_stage("group_round_1").first
    simulate_with_score(match_a, 2, 0)

    ranked = StandingService.ranked_standings(@group)
    assert ranked.first.points >= ranked.second.points
    assert_equal match_a.home_room_player, ranked.first.room_player
  end

  private

  def standing_for(room_player)
    Standing.find_by!(tournament_group: @group, room_player: room_player)
  end

  def simulate_with_score(match, home_score, away_score)
    match.update!(
      home_score: home_score,
      away_score: away_score,
      played_at: Time.current
    )
    StandingService.update_from_match!(match)
  end
end
