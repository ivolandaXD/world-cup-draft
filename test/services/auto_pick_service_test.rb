require "test_helper"

class AutoPickServiceTest < ActiveSupport::TestCase
  setup do
    @host = create_room_with_host!(name: "Auto Pick")
    @room = @host.room
    RoomService.start_room(room: @room, current_room_player: @host)
    FormationService.select_formation(room: @room, room_player: @host, formation: "4-3-3")
    @room.update!(status: :ready_for_draft)
    DraftService.start_draft(room: @room, current_room_player: @host)
    @picker = DraftService.current_picker(@room)
  end

  test "selects highest overall eligible players when not random" do
    picks = AutoPickService.call(room_player: @picker, count: 2, random: false)

    assert_equal 2, picks.size

    taken_normalized = []
    remaining = FormationService.remaining_positions(@picker)
    taken_in_room = DraftedPlayer.where(room_id: @room.id).pluck(:football_player_id)

    picks.each do |pick|
      needed_positions = remaining.select { |_, value| value.positive? }.keys
      expected = FootballPlayer.where(position: needed_positions)
        .where.not(id: taken_in_room)
        .where.not(normalized_name: taken_normalized)
        .order(overall: :desc, name: :asc)
        .first

      assert_equal expected.id, pick.id
      taken_normalized << pick.normalized_name
      remaining[pick.position] -= 1
    end
  end

  test "random mode picks eligible players without requiring highest overall" do
    picks = AutoPickService.call(room_player: @picker, count: 2, random: true)

    assert_equal 2, picks.size
    assert picks.all? { |pick| %w[GK DEF MID ATT].include?(pick.position) }
    assert_equal picks.map(&:normalized_name).uniq, picks.map(&:normalized_name)
  end

  test "available pool mode picks only from draft board options" do
    pool = DraftService.available_players_for(room_player: @picker, limit: 10)
    picks = AutoPickService.call(room_player: @picker, count: 2, from_available_pool: true)

    assert_equal 2, picks.size
    assert picks.all? { |pick| pool.map(&:id).include?(pick.id) }
  end

  test "available pool mode does not always pick highest overall from entire database" do
    pool = DraftService.available_players_for(room_player: @picker, limit: 10)
    global_best = FootballPlayer.where(position: FormationService.remaining_positions(@picker).select { |_, v| v.positive? }.keys)
      .where.not(id: DraftedPlayer.where(room_id: @room.id).select(:football_player_id))
      .order(overall: :desc)
      .first

    skip "Pool includes global best" unless pool.any? && global_best && pool.none? { |player| player.id == global_best.id }

    picks = AutoPickService.call(room_player: @picker, count: 1, from_available_pool: true)

    assert_equal 1, picks.size
    assert_includes pool.map(&:id), picks.first.id
    refute_equal global_best.id, picks.first.id
  end

  test "does not pick duplicate normalized names in same turn" do
    first = DraftService.available_players_for(room_player: @picker, limit: 1).first
    duplicate = FootballPlayer.where(normalized_name: first.normalized_name).where.not(id: first.id).first
    skip "No duplicate athlete in seed" unless duplicate

    picks = AutoPickService.call(room_player: @picker, count: 2)
    normalized = picks.map(&:normalized_name)

    assert_equal normalized.uniq, normalized
  end
end
