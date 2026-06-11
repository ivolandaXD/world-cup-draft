require "test_helper"
require_relative "../../db/seeds/football_players"

class FootballPlayersSeedTest < ActiveSupport::TestCase
  setup do
    FootballPlayer.delete_all
    DraftCompletedRoomHelper.reset_position_player_pool!
  end

  test "seed data meets minimum pool size" do
    rows = FootballPlayersSeedData.build

    assert rows.size >= 390

    by_position = rows.group_by { |row| row[:position].to_s.upcase }.transform_values(&:size)
    assert by_position.fetch("GK", 0) >= 50
    assert by_position.fetch("DEF", 0) >= 120
    assert by_position.fetch("MID", 0) >= 120
    assert by_position.fetch("ATT", 0) >= 100
  end

  test "seed is idempotent and meets minimum counts in database" do
    FootballPlayersSeed.seed!
    first_total = FootballPlayer.count

    FootballPlayersSeed.seed!
    second_total = FootballPlayer.count

    assert_equal first_total, second_total
    assert first_total >= 390
    assert FootballPlayer.goalkeepers.count >= 50
    assert FootballPlayer.defenders.count >= 120
    assert FootballPlayer.midfielders.count >= 120
    assert FootballPlayer.attackers.count >= 100
  end
end
