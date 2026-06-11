require "test_helper"

class ShareResultServiceTest < ActiveSupport::TestCase
  test "share result slug and path for completed tournament" do
    tournament = create_completed_tournament!.fetch(:tournament)
    existing = tournament.public_slug

    assert existing.present?
    assert_equal existing, ShareResultService.ensure_public_slug!(tournament)

    path = ShareResultService.public_result_path(tournament)
    assert_match(%r{\A/results/}, path)
    assert_includes path, existing
  end

  test "generates slug for manually completed tournament" do
    tournament = Tournament.create!(
      room: create_stub_room!,
      status: "completed",
      current_stage: "completed",
      started_at: Time.current,
      completed_at: Time.current
    )

    slug = ShareResultService.ensure_public_slug!(tournament)
    assert slug.present?
    assert_match(/\Aworld-cup-draft-[a-f0-9]{8}\z/, slug)
  end

  test "raises for incomplete tournament" do
    room = create_draft_completed_room!.fetch(:room)
    tournament = TournamentService.create_for_room(room: room).record

    assert_raises(ArgumentError) do
      ShareResultService.ensure_public_slug!(tournament)
    end
  end
end
