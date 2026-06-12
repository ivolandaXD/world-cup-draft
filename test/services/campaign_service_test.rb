require "test_helper"

class CampaignServiceTest < ActiveSupport::TestCase
  setup do
    data = create_draft_completed_room!
    @room = data.fetch(:room)
    @host = data.fetch(:host)
    @guest = data.fetch(:guest)

    result = TournamentService.create_for_room(room: @room)
    assert result.success?, result.error
    @tournament = @room.reload.tournament
  end

  test "reveal simulates bot-only matches silently then human match" do
    human_match = CampaignService.next_human_match(@tournament)
    assert human_match
    assert human_match.home_room_player.human? || human_match.away_room_player.human?

    result = CampaignService.reveal_next!(tournament: @tournament)
    assert result.success?, result.error

    payload = result.record
    assert payload.match.present?
    assert payload.match.played?
    assert payload.match.match_events.any?
  end

  test "includes group snapshots after each reveal during group stage" do
    result = CampaignService.reveal_next!(tournament: @tournament)
    assert result.success?, result.error

    payload = result.record
    assert payload.group_snapshots.present?, "expected standings snapshot during group stage"
    assert_equal 8, payload.group_snapshots.size

    played_standings = payload.group_snapshots.flat_map { |snapshot| snapshot[:standings] }
      .select { |standing| standing.played.positive? }
    assert played_standings.any?, "expected standings to reflect played matches"

    standing = played_standings.first
    db_standing = Standing.find(standing.id)
    assert_equal db_standing.points, standing.points
  end

  test "completes group round after all human matches revealed" do
    human_ids = TournamentService.human_player_ids(@room)
    human_matches_in_stage = @tournament.matches.for_stage("group_round_1")
      .where("home_room_player_id IN (:ids) OR away_room_player_id IN (:ids)", ids: human_ids)
      .count

    payload = nil
    human_matches_in_stage.times do
      result = CampaignService.reveal_next!(tournament: @tournament)
      assert result.success?, result.error
      payload = result.record
    end

    assert payload.stage_completed
    assert_equal "group_round_1", payload.completed_stage
    assert_equal "group_round_2", @tournament.reload.current_stage
    assert payload.group_snapshots.size == 8
  end

  test "groups are randomly distributed" do
    groups = @tournament.tournament_groups.order(:name).map do |group|
      group.group_memberships.joins(:room_player).order(:id).pluck("room_players.draft_position")
    end

    assert_equal 8, groups.size
    assert groups.all? { |members| members.size == 4 }
    refute_equal groups.first, groups.second
  end
end
