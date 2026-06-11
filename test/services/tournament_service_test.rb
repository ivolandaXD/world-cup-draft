require "test_helper"

class TournamentServiceTest < ActiveSupport::TestCase
  test "blocks creation when room is not draft completed" do
    host_result = RoomService.create_room(
      name: "Waiting",
      player_name: "Host",
      max_human_players: 4,
      pick_time_seconds: 20
    )
    assert host_result.success?, host_result.error
    waiting = host_result.record.room

    result = TournamentService.create_for_room(room: waiting)

    assert_not result.success?
    assert_equal "A sala ainda não concluiu o draft.", result.error
  end

  test "creates and advances tournament through champion" do
    data = create_draft_completed_room!
    room = data.fetch(:room)

    result = TournamentService.create_for_room(room: room)
    assert result.success?, result.error
    room.reload
    assert room.tournament?
    tournament = room.tournament
    assert_equal "active", tournament.status
    assert_equal "group_round_1", tournament.current_stage

    assert_equal 8, tournament.tournament_groups.count
    tournament.tournament_groups.each do |group|
      assert_equal 4, group.group_memberships.count
      assert_equal 4, group.standings.count
      assert_equal 6, group.matches.count
    end
    assert_equal 32, tournament.group_memberships.count
    assert_equal 48, tournament.matches.where(stage: Match::GROUP_STAGES).count

    duplicate = TournamentService.create_for_room(room: room.reload)
    assert_not duplicate.success?
    assert_equal "Já existe um torneio para esta sala.", duplicate.error

    match = tournament.matches.for_stage("group_round_1").first
    assert MatchSimulationService.call(match: match).success?
    replay = MatchSimulationService.call(match: match.reload)
    assert_not replay.success?
    assert_equal "Partida já foi simulada.", replay.error

    stages = %w[
      group_round_1 group_round_2 group_round_3
      round_of_16 quarter_finals semi_finals final
    ]

    stages.each do |stage|
      assert_equal stage, tournament.reload.current_stage
      advance = TournamentService.advance!(tournament: tournament)
      assert advance.success?, advance.error
    end

    tournament.reload
    room.reload
    assert_equal "completed", tournament.status
    assert_equal "completed", tournament.current_stage
    assert_equal "tournament_completed", room.status
    assert tournament.champion_room_player.present?
    assert tournament.runner_up_room_player.present?
    assert_equal 63, tournament.matches.played.count
    assert tournament.public_slug.present?
  end
end
