require "test_helper"

class RoomServiceTest < ActiveSupport::TestCase
  test "creates public room with host" do
    result = RoomService.create_room(
      name: "Copa",
      player_name: "Gabriel",
      max_human_players: 4,
      pick_time_seconds: 1,
      password: ""
    )

    assert result.success?
    room_player = result.record
    room = room_player.room

    assert_equal "Copa", room.name
    assert_equal 6, room.code.length
    assert room.waiting?
    assert room.public_room?
    assert room_player.is_host?
    assert_equal "Gabriel", room_player.name
  end

  test "creates private room" do
    result = RoomService.create_room(
      name: "Privada",
      player_name: "Host",
      max_human_players: 4,
      pick_time_seconds: 1,
      password: "123456"
    )

    assert result.success?
    assert result.record.room.private_room?
    assert result.record.room.authenticate("123456")
  end

  test "joins public room" do
    host_result = RoomService.create_room(
      name: "Pública",
      player_name: "Host",
      max_human_players: 4,
      pick_time_seconds: 1
    )
    code = host_result.record.room.code

    result = RoomService.join_room(code: code, player_name: "Convidado")

    assert result.success?
    assert_equal "Convidado", result.record.name
    assert_not result.record.is_host?
  end

  test "joins private room with correct password" do
    host_result = RoomService.create_room(
      name: "Privada",
      player_name: "Host",
      max_human_players: 4,
      pick_time_seconds: 1,
      password: "segredo"
    )
    code = host_result.record.room.code

    result = RoomService.join_room(code: code, player_name: "Convidado", password: "segredo")

    assert result.success?
  end

  test "blocks join with wrong password" do
    host_result = RoomService.create_room(
      name: "Privada",
      player_name: "Host",
      max_human_players: 4,
      pick_time_seconds: 1,
      password: "segredo"
    )

    result = RoomService.join_room(
      code: host_result.record.room.code,
      player_name: "Convidado",
      password: "errada"
    )

    assert_not result.success?
    assert_equal "Senha incorreta.", result.error
  end

  test "blocks join when room is full" do
    host_result = RoomService.create_room(
      name: "Cheia",
      player_name: "Host",
      max_human_players: 2,
      pick_time_seconds: 1
    )
    code = host_result.record.room.code
    RoomService.join_room(code: code, player_name: "Jogador 2")

    result = RoomService.join_room(code: code, player_name: "Jogador 3")

    assert_not result.success?
    assert_equal "A sala já está cheia.", result.error
  end

  test "blocks join when room already started" do
    host_result = RoomService.create_room(
      name: "Iniciada",
      player_name: "Host",
      max_human_players: 4,
      pick_time_seconds: 1
    )
    room = host_result.record.room
    host = host_result.record
    RoomService.start_room(room: room, current_room_player: host)

    result = RoomService.join_room(code: room.code, player_name: "Tarde")

    assert_not result.success?
    assert_equal "A partida já foi iniciada.", result.error
  end

  test "host can start room" do
    host_result = RoomService.create_room(
      name: "Start",
      player_name: "Host",
      max_human_players: 4,
      pick_time_seconds: 1
    )
    room = host_result.record.room
    host = host_result.record

    result = RoomService.start_room(room: room, current_room_player: host)

    assert result.success?
    assert room.reload.formation_selection?
    assert_not_nil room.started_at
  end

  test "non host cannot start room" do
    host_result = RoomService.create_room(
      name: "Start",
      player_name: "Host",
      max_human_players: 4,
      pick_time_seconds: 1
    )
    room = host_result.record.room
    guest_result = RoomService.join_room(code: room.code, player_name: "Convidado")

    result = RoomService.start_room(room: room, current_room_player: guest_result.record)

    assert_not result.success?
    assert_equal "Apenas o criador da sala pode iniciar a partida.", result.error
    assert room.reload.waiting?
  end
end
