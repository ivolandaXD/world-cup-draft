require "test_helper"

class PickTimeoutJobTest < ActiveJob::TestCase
  setup do
    @host = create_room_with_host!(name: "Timeout")
    @room = @host.room
    guest = join_room_as!(code: @room.code, player_name: "Guest")
    RoomService.start_room(room: @room, current_room_player: @host)
    FormationService.select_formation(room: @room, room_player: @host, formation: "4-3-3")
    FormationService.select_formation(room: @room, room_player: guest, formation: "4-4-2")
    DraftService.start_draft(room: @room, current_room_player: @host)
    @room.reload
    @turn = @room.current_pick_number
  end

  test "auto picks when timer expires for human turn" do
    picker = DraftService.current_picker(@room)
    skip "Current picker is bot" if picker.bot?

    travel_to @room.current_pick_expires_at + 1.second do
      PickTimeoutJob.perform_now(@room.id, @turn)
    end

    assert picker.reload.drafted_players.any?
  end

  test "does nothing when turn already advanced" do
    PickTimeoutJob.perform_now(@room.id, @turn - 1)

    assert_equal @turn, @room.reload.current_pick_number
  end
end
