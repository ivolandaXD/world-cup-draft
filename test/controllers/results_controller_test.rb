require "test_helper"

class ResultsControllerTest < ActionDispatch::IntegrationTest
  test "result access rules" do
    data = create_completed_tournament!
    room = data.fetch(:room)
    tournament = data.fetch(:tournament)

    get result_room_path(room.code)
    assert_redirected_to join_rooms_path(code: room.code)

    get public_result_path(slug: tournament.public_slug)
    assert_response :success
    assert_select ".result-hero__title", room.name

    get public_result_path(slug: "invalid-slug-xyz")
    assert_redirected_to root_path

    active_room = create_draft_completed_room!.fetch(:room)
    active_tournament = TournamentService.create_for_room(room: active_room).record
    active_tournament.update_column(:public_slug, "world-cup-draft-deadbeef")

    get public_result_path(slug: active_tournament.public_slug)
    assert_redirected_to root_path
  end
end
