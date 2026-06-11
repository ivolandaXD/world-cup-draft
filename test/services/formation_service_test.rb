require "test_helper"

class FormationServiceTest < ActiveSupport::TestCase
  setup do
    @host = create_room_with_host!(name: "Formação")
    @room = @host.room
    @guest = join_room_as!(code: @room.code, player_name: "Convidado")
    RoomService.start_room(room: @room, current_room_player: @host)
    @room.reload
  end

  test "lists available formations" do
    formations = FormationService.available_formations

    assert_equal 4, formations.size
    assert_equal({ "GK" => 1, "DEF" => 4, "MID" => 3, "ATT" => 3 }, formations["4-3-3"])
  end

  test "validates formation" do
    assert FormationService.valid_formation?("4-3-3")
    assert_not FormationService.valid_formation?("5-5-0")
  end

  test "returns positions for formation" do
    assert_equal({ "GK" => 1, "DEF" => 3, "MID" => 5, "ATT" => 2 }, FormationService.positions_for("3-5-2"))
  end

  test "saves formation for human player" do
    result = FormationService.select_formation(room: @room, room_player: @host, formation: "4-3-3")

    assert result.success?
    assert_equal "4-3-3", @host.reload.formation
    assert @room.reload.formation_selection?
  end

  test "rejects formation when room is waiting" do
    waiting_room = create_room_with_host!(name: "Waiting").room
    host = waiting_room.room_players.first

    result = FormationService.select_formation(room: waiting_room, room_player: host, formation: "4-3-3")

    assert_not result.success?
    assert_equal "A sala ainda não iniciou a escolha de formação.", result.error
  end

  test "rejects formation when room is ready_for_draft" do
    FormationService.select_formation(room: @room, room_player: @host, formation: "4-3-3")
    FormationService.select_formation(room: @room, room_player: @guest, formation: "4-4-2")
    @room.reload

    result = FormationService.select_formation(room: @room, room_player: @host, formation: "3-5-2")

    assert_not result.success?
    assert_equal "As formações já foram definidas.", result.error
  end

  test "rejects player from another room" do
    other_host = create_room_with_host!(name: "Outra", player_name: "Outro")
    RoomService.start_room(room: other_host.room, current_room_player: other_host)

    result = FormationService.select_formation(room: @room, room_player: other_host, formation: "4-3-3")

    assert_not result.success?
    assert_equal "Você não participa desta sala.", result.error
  end

  test "rejects invalid formation" do
    result = FormationService.select_formation(room: @room, room_player: @host, formation: "9-0-1")

    assert_not result.success?
    assert_equal "Formação inválida.", result.error
  end

  test "moves room to ready_for_draft when all humans selected" do
    FormationService.select_formation(room: @room, room_player: @host, formation: "4-3-3")
    assert @room.reload.formation_selection?

    FormationService.select_formation(room: @room, room_player: @guest, formation: "3-5-2")

    assert @room.reload.ready_for_draft?
    assert @room.all_humans_selected_formation?
  end
end
