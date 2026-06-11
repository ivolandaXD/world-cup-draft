module RoomTestHelpers
  def create_room_with_host!(name: "Test Room", player_name: "Host", max_human_players: 4, pick_time_seconds: 1, password: "")
    result = RoomService.create_room(
      name: name,
      player_name: player_name,
      max_human_players: max_human_players,
      pick_time_seconds: pick_time_seconds,
      password: password
    )
    assert result.success?, result.error
    result.record
  end

  def join_room_as!(code:, player_name:, password: nil)
    result = RoomService.join_room(code: code, player_name: player_name, password: password)
    assert result.success?, result.error
    result.record
  end
end
