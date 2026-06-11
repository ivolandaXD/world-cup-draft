require "test_helper"

class BotPickServiceTest < ActiveSupport::TestCase
  setup do
    @host = create_room_with_host!(name: "Bot Pick")
    @room = @host.room
    @guest = join_room_as!(code: @room.code, player_name: "Guest")
    RoomService.start_room(room: @room, current_room_player: @host)
    FormationService.select_formation(room: @room, room_player: @host, formation: "4-3-3")
    FormationService.select_formation(room: @room, room_player: @guest, formation: "4-4-2")
    @room.reload
    DraftService.start_draft(room: @room, current_room_player: @host)
    @room.reload
  end

  test "executes only when current picker is bot" do
    picker = DraftService.current_picker(@room)
    if picker.bot?
      result = BotPickService.call(room: @room, expected_turn_number: @room.current_pick_number)
      assert result.success?
      assert picker.reload.drafted_players.any?
    else
      result = BotPickService.call(room: @room, expected_turn_number: @room.current_pick_number)
      assert_not result.success?
      assert_equal "O jogador atual não é um bot.", result.error
    end
  end

  test "ignores stale turn numbers" do
    result = BotPickService.call(room: @room, expected_turn_number: @room.current_pick_number + 99)

    assert_not result.success?
    assert_equal "Não é o turno esperado.", result.error
  end
end
