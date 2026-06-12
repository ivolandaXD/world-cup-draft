require "test_helper"

class DraftServiceTest < ActiveSupport::TestCase
  include ActiveJob::TestHelper

  setup do
    @host_result = RoomService.create_room(
      name: "Draft Room",
      player_name: "Host",
      max_human_players: 4,
      pick_time_seconds: 1
    )
    assert @host_result.success?, @host_result.error
    @host = @host_result.record
    @room = @host.room
    @guest = RoomService.join_room(code: @room.code, player_name: "Guest").record

    RoomService.start_room(room: @room, current_room_player: @host)
    FormationService.select_formation(room: @room, room_player: @host, formation: "4-3-3")
    FormationService.select_formation(room: @room, room_player: @guest, formation: "4-4-2")
    @room.reload
  end

  test "host starts draft and creates bots to reach tournament size" do
    assert @room.ready_for_draft?

    result = DraftService.start_draft(room: @room, current_room_player: @host)

    assert result.success?
    @room.reload
    assert @room.drafting?
    assert_equal Room::TOURNAMENT_SIZE, @room.room_players.count
    assert_equal Room::TOURNAMENT_SIZE - 2, @room.room_players.bot.count
    assert_equal Room::TOURNAMENT_SIZE, @room.room_players.where.not(draft_position: nil).count
    assert_equal 1, @room.current_pick_number
    assert_equal 1, @room.current_draft_round
    assert_equal @room.room_players.find_by(draft_position: 1).id, @room.current_room_player_id
  end

  test "non-host cannot start draft" do
    result = DraftService.start_draft(room: @room, current_room_player: @guest)

    assert_not result.success?
    assert_equal "Apenas o criador da sala pode iniciar o draft.", result.error
  end

  test "cannot start draft when room is not ready_for_draft" do
    waiting_room = create_room_with_host!(name: "Waiting").room

    result = DraftService.start_draft(room: waiting_room, current_room_player: waiting_room.room_players.first)

    assert_not result.success?
    assert_equal "A sala não está pronta para o draft.", result.error
  end

  test "players_per_turn returns 2 for rounds 1 to 5 and 1 for round 6" do
    assert_equal 2, DraftService.players_per_turn(1)
    assert_equal 2, DraftService.players_per_turn(5)
    assert_equal 1, DraftService.players_per_turn(6)
  end

  test "snake draft order alternates by round" do
    DraftService.start_draft(room: @room, current_room_player: @host)
    @room.reload

    round1 = DraftService.draft_order_for_round(@room, 1).map(&:draft_position)
    round2 = DraftService.draft_order_for_round(@room, 2).map(&:draft_position)

    size = Room::TOURNAMENT_SIZE
    assert_equal (1..size).to_a, round1
    assert_equal (1..size).to_a.reverse, round2
  end

  test "picker_for_turn follows snake order" do
    DraftService.start_draft(room: @room, current_room_player: @host)
    @room.reload

    size = Room::TOURNAMENT_SIZE
    assert_equal 1, DraftService.picker_for_turn(@room, 1).draft_position
    assert_equal size, DraftService.picker_for_turn(@room, size + 1).draft_position
    assert_equal 1, DraftService.picker_for_turn(@room, (size * 2) + 1).draft_position
  end

  test "available_players_for respects position and normalized_name rules" do
    DraftService.start_draft(room: @room, current_room_player: @host)
    picker = DraftService.current_picker(@room)

    available = DraftService.available_players_for(room_player: picker, limit: 10)
    assert available.any?
    assert available.all? { |player| %w[GK DEF MID ATT].include?(player.position) }
    assert_equal available.map(&:normalized_name).uniq, available.map(&:normalized_name)

    first = available.first
    slot = FormationLayoutService.slots_for(picker.formation).find { |s| s.position == first.position }
    DraftedPlayer.create!(
      room: @room,
      room_player: picker,
      football_player: first,
      formation_slot: slot.key,
      draft_round: 1,
      pick_number: 1,
      pick_position: 1,
      turn_number: 0
    )

    refreshed = DraftService.available_players_for(room_player: picker.reload, limit: 10)
    assert_not_includes refreshed.map(&:id), first.id

    duplicate_name = FootballPlayer.where(normalized_name: first.normalized_name).where.not(id: first.id).first
  skip "No alternate version in seed" unless duplicate_name

    assert_not_includes refreshed.map(&:id), duplicate_name.id
  end

  test "available_players_for excludes normalized names drafted by other teams in room" do
    DraftService.start_draft(room: @room, current_room_player: @host)
    picker = DraftService.current_picker(@room)
    other = @room.room_players.where.not(id: picker.id).first

    pele = FootballPlayer.find_by(normalized_name: "pele", position: "ATT")
    skip "Pelé not in seed" unless pele

    DraftedPlayer.create!(
      room: @room,
      room_player: other,
      football_player: pele,
      formation_slot: formation_slot_for(other.formation, "ATT"),
      draft_round: 1,
      pick_number: 1,
      pick_position: 1,
      turn_number: 0
    )

    available = DraftService.available_players_for(room_player: picker, limit: 20)
    normalized = available.map(&:normalized_name)

    assert_not_includes normalized, "pele"
  end

  test "process_turn_timeout auto picks when time expired" do
    DraftService.start_draft(room: @room, current_room_player: @host)
    @room.reload
    picker = DraftService.current_picker(@room)
    turn = @room.current_pick_number

    @room.update!(current_pick_expires_at: 1.second.ago)

    result = DraftService.process_turn_timeout(room: @room, expected_turn_number: turn)

    assert result.success?, result.error
    assert picker.drafted_players.count.positive? || @room.reload.current_pick_number > turn
  end

  test "human can pick with player ids only and auto-assigns formation slots" do
    DraftService.start_draft(room: @room, current_room_player: @host)
    picker = DraftService.current_picker(@room)
    skip "First picker is bot in this shuffle" if picker.bot?

    players = AutoPickService.call(room_player: picker, count: 2)
    result = DraftService.pick_players(
      room: @room,
      room_player: picker,
      football_player_ids: players.map(&:id)
    )

    assert result.success?, result.error
    assert_equal 2, picker.drafted_players.count
    assert picker.drafted_players.all? { |dp| dp.formation_slot.present? }
    assert_equal 2, @room.reload.current_pick_number
  end

  test "human can pick on their turn and advances draft" do
    DraftService.start_draft(room: @room, current_room_player: @host)
    picker = DraftService.current_picker(@room)
    skip "First picker is bot in this shuffle" if picker.bot?

    players = AutoPickService.call(room_player: picker, count: 2)
    result = DraftService.pick_players(
      room: @room,
      room_player: picker,
      picks: picks_from_players(picker, players)
    )

    assert result.success?, result.error
    assert_equal 2, picker.drafted_players.count
    assert_equal 2, @room.reload.current_pick_number
  end

  test "blocks pick when it is not the player turn" do
    DraftService.start_draft(room: @room, current_room_player: @host)
    picker = DraftService.current_picker(@room)
    other = @room.room_players.human.where.not(id: picker.id).first || @guest

    result = DraftService.pick_players(
      room: @room,
      room_player: other,
      football_player_ids: [ FootballPlayer.first.id ]
    )

    assert_not result.success?
    assert_equal "Não é a sua vez.", result.error
  end

  test "blocks wrong number of players for the turn" do
    DraftService.start_draft(room: @room, current_room_player: @host)
    picker = DraftService.current_picker(@room)
    skip "First picker is bot" if picker.bot?

    player = DraftService.available_players_for(room_player: picker, limit: 1).first
    result = DraftService.pick_players(
      room: @room,
      room_player: picker,
      football_player_ids: [ player.id ]
    )

    assert_not result.success?
    assert_match(/exatamente 2/, result.error)
  end
end
