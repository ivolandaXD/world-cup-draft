require "test_helper"

class RoomsControllerTest < ActionDispatch::IntegrationTest
  test "host is redirected to formation after start" do
    post rooms_path, params: {
      room: {
        name: "Copa",
        player_name: "Host",
        max_human_players: 4,
        pick_time_seconds: 1
      }
    }
    room = Room.last

    post start_room_path(room.code)

    assert_redirected_to formation_room_path(room.code)
    follow_redirect!
    assert_response :success
    assert_select "h1", "Escolha de formação"
  end

  test "participant can select valid formation" do
    post rooms_path, params: {
      room: { name: "Copa", player_name: "Host", max_human_players: 4, pick_time_seconds: 40 }
    }
    room = Room.last
    post start_room_path(room.code)
    follow_redirect!

    post formation_room_path(room.code), params: { formation: "4-4-2" }

    assert_redirected_to formation_room_path(room.code)
    assert_equal "4-4-2", room.room_players.find_by(name: "Host").formation
  end

  test "rejects invalid formation" do
    post rooms_path, params: {
      room: { name: "Copa", player_name: "Host", max_human_players: 4, pick_time_seconds: 40 }
    }
    room = Room.last
    post start_room_path(room.code)
    follow_redirect!

    post formation_room_path(room.code), params: { formation: "9-9-9" }

    assert_response :unprocessable_entity
    assert_select ".alert", /Formação inválida/
  end

  test "host sees start draft button when solo and formation selected" do
    post rooms_path, params: {
      room: { name: "Copa", player_name: "Host", max_human_players: 4, pick_time_seconds: 40 }
    }
    room = Room.last
    post start_room_path(room.code)
    follow_redirect!

    post formation_room_path(room.code), params: { formation: "4-4-2" }
    follow_redirect!

    assert room.reload.ready_for_draft?
    assert_select "form[action=?]", draft_start_room_path(room.code)
    assert_select "button", "Iniciar draft"
  end

  test "guest is redirected to join when accessing formation without session" do
    post rooms_path, params: {
      room: { name: "Copa", player_name: "Host", max_human_players: 4, pick_time_seconds: 40 }
    }
    room = Room.last
    post start_room_path(room.code)

    reset!
    get formation_room_path(room.code)

    assert_redirected_to join_rooms_path(code: room.code)
  end
end
