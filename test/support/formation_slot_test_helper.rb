module FormationSlotTestHelper
  def formation_slot_for(formation, position, index = 0)
    FormationLayoutService.slots_for(formation)
      .select { |slot| slot.position == position }[index].key
  end

  def picks_from_players(room_player, players)
    FormationLayoutService.assign_slots(room_player, players).map do |assignment|
      {
        football_player_id: assignment[:football_player].id,
        formation_slot: assignment[:formation_slot]
      }
    end
  end
end
