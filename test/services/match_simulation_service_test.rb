require "test_helper"

class MatchSimulationServiceTest < ActiveSupport::TestCase
  setup do
    data = create_draft_completed_room!
    @room = data[:room]
    @tournament = TournamentService.create_for_room(room: @room).record
    @group_match = @tournament.matches.for_stage("group_round_1").first
  end

  test "simulates unplayed match with score and events" do
    result = MatchSimulationService.call(match: @group_match.reload)

    assert result.success?
    match = result.record
    assert match.played?
    assert_not_nil match.home_score
    assert_not_nil match.away_score
    assert_equal match.home_score + match.away_score, match.match_events.count
  end

  test "does not simulate played match again" do
    MatchSimulationService.call(match: @group_match.reload)
    result = MatchSimulationService.call(match: @group_match.reload)

    assert_not result.success?
    assert_equal "Partida já foi simulada.", result.error
  end

  test "allows draw in group stage" do
    allow_draw = false
    4.times do
      match = @group_match.reload
      match.update!(home_score: nil, away_score: nil, played_at: nil, winner_room_player: nil)
      match.match_events.delete_all
      MatchSimulationService.call(match: match)
      allow_draw = true if match.reload.home_score == match.away_score
      break if allow_draw
    end

    assert allow_draw, "expected at least one draw across simulations"
  end

  test "knockout match has winner and no tie" do
    3.times do
      result = TournamentService.advance!(tournament: @tournament.reload)
      assert result.success?, result.error
    end

    knockout_match = @tournament.reload.matches.for_stage("round_of_16").unplayed.first
    assert knockout_match, "expected round of 16 match"

    result = MatchSimulationService.call(match: knockout_match)
    match = result.record

    assert match.winner_room_player.present?
    assert_not_equal match.home_score, match.away_score
  end
end
