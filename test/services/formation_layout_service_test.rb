require "test_helper"

class FormationLayoutServiceTest < ActiveSupport::TestCase
  test "4-3-3 has eleven unique slots with labels" do
    slots = FormationLayoutService.slots_for("4-3-3")

    assert_equal 11, slots.size
    assert_equal 11, slots.map(&:key).uniq.size
    assert_equal 3, slots.count { |slot| slot.position == "MID" }
    assert_equal %w[MC MEI VOL], slots.select { |slot| slot.position == "MID" }.map(&:label).sort
  end

  test "assign_slots picks compatible open slots" do
    room = Room.create!(name: "Layout", code: "LAY001", max_human_players: 4, pick_time_seconds: 20, status: :drafting)
    room_player = room.room_players.create!(name: "P", kind: :human, formation: "4-3-3", draft_position: 1)
    mid = FootballPlayer.create!(name: "Mid", country: "Brazil", world_cup_year: 1970, position: "MID", overall: 88)

    assignments = FormationLayoutService.assign_slots(room_player, [ mid ])

    assert_equal 1, assignments.size
    assert_equal "MID", assignments.first[:football_player].position
    assert_includes %w[vol mc mei], assignments.first[:formation_slot]
  end
end
