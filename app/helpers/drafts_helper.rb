module DraftsHelper
  def draft_status_label(room)
    {
      "drafting" => "Draft em andamento",
      "draft_completed" => "Draft concluído"
    }.fetch(room.status, room.status)
  end

  def positions_needed_summary(room_player)
    return "" unless room_player&.formation

    remaining = FormationService.remaining_positions(room_player)
    needed = FormationService.positions_for(room_player.formation)

    needed.map do |position, total|
      "#{position}: #{total - remaining[position]}/#{total}"
    end.join(" · ")
  end

  def draft_player_card(player)
    "#{player.name} — #{player.country} · #{player.world_cup_year} · #{player.position} · OVR #{player.overall}"
  end
end
