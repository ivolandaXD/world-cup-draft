require "test_helper"

class RoomMembershipTest < ActionDispatch::IntegrationTest
  test "non participant is redirected to join" do
    post rooms_path, params: {
      room: { name: "Membership", player_name: "Host", max_human_players: 4, pick_time_seconds: 1 }
    }
    room = Room.last

    reset!
    get room_path(room.code)
    assert_redirected_to join_rooms_path(code: room.code)

    get formation_room_path(room.code)
    assert_redirected_to join_rooms_path(code: room.code)

    get draft_room_path(room.code)
    assert_redirected_to join_rooms_path(code: room.code)

    get tournament_room_path(room.code)
    assert_redirected_to join_rooms_path(code: room.code)

    get result_room_path(room.code)
    assert_redirected_to join_rooms_path(code: room.code)
  end

  test "participant accesses lobby and formation" do
    post rooms_path, params: {
      room: { name: "Membership", player_name: "Host", max_human_players: 4, pick_time_seconds: 1 }
    }
    room = Room.last

    get room_path(room.code)
    assert_response :success

    post start_room_path(room.code)
    follow_redirect!
    assert_response :success
    assert_select "h1", "Escolha de formação"
  end

  test "draft redirects when formation is incomplete" do
    post rooms_path, params: {
      room: { name: "Draft Gate", player_name: "Host", max_human_players: 4, pick_time_seconds: 1 }
    }
    room = Room.last
    post start_room_path(room.code)

    get draft_room_path(room.code)
    assert_redirected_to formation_room_path(room.code)
  end

  test "public result opens without session" do
    data = create_completed_tournament!
    tournament = data.fetch(:tournament)

    reset!
    get public_result_path(slug: tournament.public_slug)
    assert_response :success
  end
end
