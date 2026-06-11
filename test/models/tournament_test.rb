require "test_helper"

class TournamentTest < ActiveSupport::TestCase
  setup do
    @room = create_stub_room!
  end

  test "valid tournament" do
    tournament = Tournament.new(
      room: @room,
      status: "active",
      current_stage: "group_round_1",
      started_at: Time.current
    )

    assert tournament.valid?, tournament.errors.full_messages.to_sentence
  end

  test "requires unique room" do
    Tournament.create!(room: @room, status: "active", current_stage: "group_round_1", started_at: Time.current)
    duplicate = Tournament.new(room: @room, status: "active", current_stage: "group_round_1")

    assert_not duplicate.valid?
  end

  test "validates unique public slug when present" do
    Tournament.create!(room: @room, status: "completed", current_stage: "completed", public_slug: "world-cup-draft-abc12345")
    other_room = create_stub_room!
    duplicate = Tournament.new(
      room: other_room,
      status: "completed",
      current_stage: "completed",
      public_slug: "world-cup-draft-abc12345"
    )

    assert_not duplicate.valid?
    assert_includes duplicate.errors[:public_slug], "has already been taken"
  end
end
