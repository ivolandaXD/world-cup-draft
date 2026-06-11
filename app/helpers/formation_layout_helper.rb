module FormationLayoutHelper
  def formation_pitch_slots(room_player)
    FormationLayoutService.slots_for(room_player.formation)
  end

  def formation_box_score_slots(room_player)
    FormationLayoutService.box_score_slots_for(room_player.formation)
  end

  def drafted_player_by_slot(room_player)
    room_player.drafted_players.includes(:football_player).index_by(&:formation_slot)
  end

  def formation_slot_label(formation, slot_key)
    FormationLayoutService.slot_for(formation, slot_key)&.label || slot_key&.upcase
  end

  def pitch_badge_number(player)
    ((player.id * 7 + player.overall) % 98) + 1
  end

  def pitch_display_name(player)
    ascii = player.name.to_s.unicode_normalize(:nfkd).encode("ASCII", replace: "").strip.upcase
    ascii.length > 9 ? "#{ascii[0, 8]}…" : ascii
  end
end
