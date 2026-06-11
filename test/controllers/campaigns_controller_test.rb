require "test_helper"

class CampaignsControllerTest < ActionDispatch::IntegrationTest
  test "show requires membership" do
    data = create_draft_completed_room!
    room = data.fetch(:room)
    TournamentService.create_for_room(room: room)

    get campaign_room_path(room.code)
    assert_redirected_to join_rooms_path(code: room.code)
  end
end
