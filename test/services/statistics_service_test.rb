require "test_helper"

class StatisticsServiceTest < ActiveSupport::TestCase
  test "aggregates statistics for completed tournament" do
    data = create_completed_tournament!
    tournament = data.fetch(:tournament)
    champion = tournament.champion_room_player

    scorers = StatisticsService.top_scorers(tournament: tournament, limit: 10)
    assert scorers.any?
    assert scorers.first[:goals].positive?
    assert scorers.each_cons(2).all? { |a, b| a[:goals] >= b[:goals] }

    top = StatisticsService.top_scorer(tournament: tournament)
    assert_equal scorers.first[:football_player], top[:football_player]

    mvp = StatisticsService.best_player(tournament: tournament)
    assert mvp[:score].positive?
    assert mvp[:football_player].present?

    campaign = StatisticsService.team_campaign(tournament: tournament, room_player: champion)
    assert campaign[:played].positive?
    assert campaign[:matches].any?

    champion_campaign = StatisticsService.champion_campaign(tournament: tournament)
    assert champion_campaign[:matches].all? do |entry|
      match = entry[:match]
      [ match.home_room_player_id, match.away_room_player_id ].include?(champion.id)
    end

    ranking = StatisticsService.final_ranking(tournament: tournament)
    assert_equal champion, ranking.first[:room_player]
    assert_equal :champion, ranking.first[:group]
    assert_equal :runner_up, ranking.second[:group]

    payload = StatisticsService.result_payload(tournament: tournament)
    assert payload[:champion].present?
    assert payload[:runner_up].present?
    assert payload[:final_match].present?
    assert payload[:top_scorers].any?
    assert payload[:best_player].present?
  end
end
