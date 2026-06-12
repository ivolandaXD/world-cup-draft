require "test_helper"

class DraftsSyncTest < ActionDispatch::IntegrationTest
  test "sync returns turbo streams for drafting room member" do
    post rooms_path, params: {
      room: { name: "Copa", player_name: "Host", max_human_players: 4, pick_time_seconds: 1 }
    }
    room = Room.last
    post start_room_path(room.code)
    follow_redirect!
    post formation_room_path(room.code), params: { formation: "4-4-2" }
    follow_redirect!
    post draft_start_room_path(room.code)
    follow_redirect!

    room.reload
    assert room.drafting?

    get draft_sync_room_path(room.code), headers: { Accept: "text/vnd.turbo-stream.html" }

    assert_response :success
    assert_includes response.body, "turbo-stream"
    assert_includes response.body, 'target="draft_status"'

    picker = DraftService.current_picker(room)
    unless picker&.human? && picker.id == room.human_players.first.id
      assert_includes response.body, 'target="draft_board"'
    end
  end
end
