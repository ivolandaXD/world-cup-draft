require "test_helper"

class TournamentsControllerTest < ActionDispatch::IntegrationTest
  test "redirects visitors without session to join" do
    room = create_stub_room!(status: :tournament)
    get tournament_room_path(room.code)
    assert_redirected_to join_rooms_path(code: room.code)
  end

  test "tournament start rules via service" do
    data = create_draft_completed_room!
    room = data.fetch(:room)
    host = data.fetch(:host)

    result = TournamentService.create_for_room(room: room)
    assert result.success?, result.error
    assert room.reload.tournament?
    assert host.is_host?

    duplicate = TournamentService.create_for_room(room: room.reload)
    assert_not duplicate.success?
    assert_equal "Já existe um torneio para esta sala.", duplicate.error
  end
end
