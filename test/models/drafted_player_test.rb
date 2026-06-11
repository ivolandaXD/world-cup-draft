require "test_helper"

class DraftedPlayerTest < ActiveSupport::TestCase
  setup do
    @room = Room.create!(
      name: "Drafted",
      code: "DRAFT01",
      max_human_players: 4,
      pick_time_seconds: 20,
      status: :drafting
    )
    @room_player = @room.room_players.create!(name: "Player", kind: :human, formation: "4-3-3", draft_position: 1)
    @gk = FootballPlayer.create!(name: "Keeper", country: "Brazil", world_cup_year: 1970, position: "GK", overall: 90)
    @def = FootballPlayer.create!(name: "Defender", country: "Brazil", world_cup_year: 1970, position: "DEF", overall: 88)
    @att = FootballPlayer.create!(name: "Striker", country: "Brazil", world_cup_year: 1970, position: "ATT", overall: 95)
    @att_alt = FootballPlayer.create!(name: "Striker", country: "Brazil", world_cup_year: 1962, position: "ATT", overall: 93)
  end

  test "prevents duplicate football_player in same room" do
    DraftedPlayer.create!(
      room: @room,
      room_player: @room_player,
      football_player: @gk,
      formation_slot: formation_slot_for("4-3-3", "GK"),
      draft_round: 1,
      pick_number: 1,
      pick_position: 1,
      turn_number: 1
    )

    duplicate = DraftedPlayer.new(
      room: @room,
      room_player: @room.room_players.create!(name: "Other", kind: :bot, formation: "4-4-2", draft_position: 2),
      football_player: @gk,
      formation_slot: formation_slot_for("4-4-2", "GK"),
      pick_number: 2,
      pick_position: 1,
      turn_number: 2
    )

    assert_not duplicate.valid?
    assert_includes duplicate.errors[:football_player], "já foi escolhido nesta sala"
  end

  test "prevents two versions of same athlete on roster" do
    DraftedPlayer.create!(
      room: @room,
      room_player: @room_player,
      football_player: @att,
      formation_slot: formation_slot_for("4-3-3", "ATT", 0),
      draft_round: 1,
      pick_number: 1,
      pick_position: 1,
      turn_number: 1
    )

    duplicate = DraftedPlayer.new(
      room: @room,
      room_player: @room_player,
      football_player: @att_alt,
      formation_slot: formation_slot_for("4-3-3", "ATT", 1),
      pick_number: 2,
      pick_position: 2,
      turn_number: 1
    )

    assert_not duplicate.valid?
    assert_includes duplicate.errors[:football_player], "já existe outra versão deste atleta no elenco"
  end

  test "prevents exceeding position limits" do
    4.times do |index|
      defender = FootballPlayer.create!(
        name: "Def #{index}",
        country: "Brazil",
        world_cup_year: 1974,
        position: "DEF",
        overall: 80 + index
      )
      DraftedPlayer.create!(
        room: @room,
        room_player: @room_player,
        football_player: defender,
        formation_slot: formation_slot_for("4-3-3", "DEF", index),
        draft_round: 1,
        pick_number: index + 1,
        pick_position: 1,
        turn_number: index + 1
      )
    end

    extra = DraftedPlayer.new(
      room: @room,
      room_player: @room_player,
      football_player: @def,
      formation_slot: formation_slot_for("4-3-3", "MID"),
      pick_number: 10,
      pick_position: 1,
      turn_number: 10
    )

    assert_not extra.valid?
    assert_includes extra.errors[:football_player], "não é necessário para a formação atual"
  end

  test "prevents more than eleven players per roster" do
    slots = FormationLayoutService.slots_for("4-3-3")
    slots.each_with_index do |slot, index|
      player = FootballPlayer.create!(
        name: "Player #{index}",
        country: "Brazil",
        world_cup_year: 1982,
        position: slot.position,
        overall: 70 + index
      )
      DraftedPlayer.create!(
        room: @room,
        room_player: @room_player,
        football_player: player,
        formation_slot: slot.key,
        draft_round: 1,
        pick_number: index + 1,
        pick_position: 1,
        turn_number: index + 1
      )
    end

    extra = DraftedPlayer.new(
      room: @room,
      room_player: @room_player,
      football_player: @gk,
      formation_slot: "gol",
      pick_number: 12,
      pick_position: 1,
      turn_number: 12
    )

    assert_not extra.valid?
    assert_includes extra.errors[:base], "O elenco já possui 11 jogadores."
  end
end
