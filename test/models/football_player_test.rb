require "test_helper"

class FootballPlayerTest < ActiveSupport::TestCase
  test "valid with all required fields" do
    player = build_player(name: "Test Striker Alpha")

    assert player.valid?
    assert_equal "test_striker_alpha", player.normalized_name
  end

  test "invalid without name" do
    player = build_player(name: nil)

    assert_not player.valid?
    assert_includes player.errors[:name], "can't be blank"
  end

  test "invalid without country" do
    player = build_player(country: nil)

    assert_not player.valid?
    assert_includes player.errors[:country], "can't be blank"
  end

  test "invalid without year" do
    player = build_player(world_cup_year: nil)

    assert_not player.valid?
    assert_includes player.errors[:world_cup_year], "can't be blank"
  end

  test "invalid without position" do
    player = build_player(position: nil)

    assert_not player.valid?
    assert_includes player.errors[:position], "can't be blank"
  end

  test "invalid without overall" do
    player = build_player(overall: nil)

    assert_not player.valid?
    assert_includes player.errors[:overall], "can't be blank"
  end

  test "rejects invalid position" do
    player = build_player(position: "ST")

    assert_not player.valid?
    assert_includes player.errors[:position], "is not included in the list"
  end

  test "rejects overall below 60" do
    player = build_player(overall: 59)

    assert_not player.valid?
    assert player.errors[:overall].any?
  end

  test "rejects overall above 99" do
    player = build_player(overall: 100)

    assert_not player.valid?
    assert player.errors[:overall].any?
  end

  test "rejects invalid world cup year" do
    player = build_player(world_cup_year: 1942)

    assert_not player.valid?
    assert_includes player.errors[:world_cup_year], "is not included in the list"
  end

  test "generates normalized_name automatically" do
    player = build_player(name: "Cristiano Ronaldo Test")

    assert player.valid?
    assert_equal "cristiano_ronaldo_test", player.normalized_name
  end

  test "preserves explicit normalized_name" do
    player = build_player(name: "Diego Maradona Test", normalized_name: "diego_maradona_test")

    assert player.valid?
    assert_equal "diego_maradona_test", player.normalized_name
  end

  test "allows multiple versions in different years" do
    FootballPlayer.create!(name: "Versioned Player", country: "Brazil", world_cup_year: 1970, position: "ATT", overall: 99)
    player = build_player(name: "Versioned Player", world_cup_year: 1962, overall: 96)

    assert player.valid?
  end

  test "does not allow duplicate normalized_name in same year" do
    FootballPlayer.create!(name: "Unique Player", country: "Brazil", world_cup_year: 1970, position: "ATT", overall: 99)
    duplicate = build_player(name: "Unique Player", world_cup_year: 1970, overall: 95)

    assert_not duplicate.valid?
    assert_includes duplicate.errors[:normalized_name], "has already been taken"
  end

  test "position scopes work" do
    before_gk = FootballPlayer.goalkeepers.count
    before_def = FootballPlayer.defenders.count

    FootballPlayer.create!(name: "Scope Keeper", country: "Italy", world_cup_year: 2006, position: "GK", overall: 94)
    FootballPlayer.create!(name: "Scope Defender", country: "Italy", world_cup_year: 1994, position: "DEF", overall: 95)

    assert_equal before_gk + 1, FootballPlayer.goalkeepers.count
    assert_equal before_def + 1, FootballPlayer.defenders.count
    assert_equal 1, FootballPlayer.by_position("DEF").where(name: "Scope Defender").count
  end

  private

  def build_player(overrides = {})
    FootballPlayer.new({
      name: "Test Player #{SecureRandom.hex(3)}",
      country: "Brazil",
      world_cup_year: 1970,
      position: "ATT",
      overall: 99
    }.merge(overrides))
  end
end
