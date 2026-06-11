require "test_helper"

class RoomPlayerTest < ActiveSupport::TestCase
  setup do
    @room = Room.create!(name: "Sala", code: "PLAY01", status: :waiting, max_human_players: 2, pick_time_seconds: 40)
  end

  test "requires name" do
    player = @room.room_players.build(kind: :human)

    assert_not player.valid?
    assert_includes player.errors[:name], "can't be blank"
  end

  test "requires kind" do
    player = RoomPlayer.new(room: @room, name: "Jogador", kind: nil)

    assert_not player.valid?
    assert player.errors[:kind].any?
  end

  test "allows only one host per room" do
    @room.room_players.create!(name: "Host", kind: :human, is_host: true)
    second_host = @room.room_players.build(name: "Outro", kind: :human, is_host: true)

    assert_not second_host.valid?
    assert_includes second_host.errors[:is_host], "já existe um host nesta sala"
  end

  test "assigns team name automatically" do
    player = @room.room_players.create!(name: "Pedro", kind: :human, is_host: true)

    assert_equal "Pedro FC", player.team_name
  end

  test "accepts valid formation" do
    player = @room.room_players.build(name: "Jogador", kind: :human, formation: "4-3-3")

    assert player.valid?
  end

  test "rejects invalid formation" do
    player = @room.room_players.build(name: "Jogador", kind: :human, formation: "5-5-0")

    assert_not player.valid?
    assert_includes player.errors[:formation], "is not included in the list"
  end

  test "allows nil formation before selection" do
    player = @room.room_players.build(name: "Jogador", kind: :human)

    assert player.valid?
    assert_not player.formation_selected?
  end

  test "blocks join when room is full" do
    @room.room_players.create!(name: "Host", kind: :human, is_host: true)
    @room.room_players.create!(name: "Jogador 2", kind: :human)

    extra = @room.room_players.build(name: "Jogador 3", kind: :human)

    assert_not extra.valid?
    assert_includes extra.errors[:base], "A sala já está cheia."
  end

  test "attack and defense ratings average position groups" do
    player = @room.room_players.create!(name: "Manager", kind: :human, is_host: true, formation: "4-3-3")
    att = FootballPlayer.create!(name: "Striker", country: "Brazil", world_cup_year: 1970, position: "ATT", overall: 90)
    mid = FootballPlayer.create!(name: "Mid", country: "Brazil", world_cup_year: 1970, position: "MID", overall: 80)
    def_player = FootballPlayer.create!(name: "Def", country: "Brazil", world_cup_year: 1970, position: "DEF", overall: 70)

    [ [ att, "pe" ], [ mid, "vol" ], [ def_player, "ld" ] ].each_with_index do |(football_player, slot), index|
      player.drafted_players.create!(
        room: @room,
        football_player: football_player,
        formation_slot: slot,
        draft_round: 1,
        pick_number: index + 1,
        pick_position: 1,
        turn_number: index + 1
      )
    end

    assert_equal 85, player.attack_rating
    assert_equal 70, player.defense_rating
  end
end
