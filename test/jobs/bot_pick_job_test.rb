require "test_helper"

class BotPickJobTest < ActiveJob::TestCase
  setup do
    @host = create_room_with_host!(name: "Bot Job")
    @room = @host.room
    guest = join_room_as!(code: @room.code, player_name: "Guest")
    RoomService.start_room(room: @room, current_room_player: @host)
    FormationService.select_formation(room: @room, room_player: @host, formation: "4-3-3")
    FormationService.select_formation(room: @room, room_player: guest, formation: "4-4-2")
    DraftService.start_draft(room: @room, current_room_player: @host)
    @room.reload
    @turn = @room.current_pick_number
  end

  test "performs bot pick when current picker is bot" do
    picker = DraftService.current_picker(@room)
    skip "Current picker is human" unless picker.bot?

    BotPickJob.perform_now(@room.id, @turn)

    assert picker.reload.drafted_players.any?
  end

  test "does nothing for stale turn number" do
    picker = DraftService.current_picker(@room)
    count_before = picker.drafted_players.count

    BotPickJob.perform_now(@room.id, @turn + 50)

    assert_equal count_before, picker.reload.drafted_players.count
  end
end
