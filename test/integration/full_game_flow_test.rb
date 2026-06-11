require "test_helper"

class FullGameFlowTest < ActiveSupport::TestCase
  test "early phases from room creation through draft start" do
    host_result = RoomService.create_room(
      name: "Copa Teste",
      player_name: "Host",
      max_human_players: 4,
      pick_time_seconds: 1
    )
    assert host_result.success?, host_result.error
    host = host_result.record
    room = host.room

    guest_result = RoomService.join_room(code: room.code, player_name: "Convidado")
    assert guest_result.success?, guest_result.error

    start = RoomService.start_room(room: room, current_room_player: host)
    assert start.success?, start.error
    room.reload
    assert room.formation_selection?

    FormationService.select_formation(room: room, room_player: host, formation: "4-3-3")
    FormationService.select_formation(room: room, room_player: guest_result.record, formation: "4-4-2")
    room.reload
    assert room.ready_for_draft?

    draft_start = DraftService.start_draft(room: room, current_room_player: host)
    assert draft_start.success?, draft_start.error
    room.reload

    assert room.drafting?
    assert_equal Room::TOURNAMENT_SIZE, room.room_players.count
    assert room.room_players.all?(&:formation)
    assert room.room_players.all?(&:draft_position)

    result = DraftService.auto_pick_current_turn(room: room)
    assert result.success?, result.error
  end
end
