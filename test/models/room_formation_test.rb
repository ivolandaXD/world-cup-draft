require "test_helper"

class RoomFormationTest < ActiveSupport::TestCase
  setup do
    @room = Room.create!(name: "Sala", code: "FORM01", status: :formation_selection, max_human_players: 4, pick_time_seconds: 40)
  end

  test "all_humans_selected_formation? is false when someone has not selected" do
    @room.room_players.create!(name: "A", kind: :human, formation: "4-3-3")
    @room.room_players.create!(name: "B", kind: :human)

    assert_not @room.all_humans_selected_formation?
  end

  test "all_humans_selected_formation? is true when all humans selected" do
    @room.room_players.create!(name: "A", kind: :human, formation: "4-3-3")
    @room.room_players.create!(name: "B", kind: :human, formation: "4-4-2")

    assert @room.all_humans_selected_formation?
  end
end
