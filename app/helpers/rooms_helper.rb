module RoomsHelper
  def lobby_status_label(room)
    {
      "waiting" => "Aguardando jogadores",
      "formation_selection" => "Escolha de formação",
      "ready_for_draft" => "Pronta para o draft",
      "drafting" => "Draft em andamento",
      "draft_completed" => "Draft concluído",
      "tournament" => "Copa em andamento",
      "tournament_completed" => "Copa concluída"
    }.fetch(room.status, room.status)
  end

  def formation_positions_text(formation)
    positions = FormationService.positions_for(formation)
    return "" unless positions

    positions.map { |position, count| "#{position}: #{count}" }.join(" · ")
  end

  def room_player_formation_status(room_player)
    if room_player.formation_selected?
      "#{room_player.formation} selecionado"
    else
      "aguardando"
    end
  end
end
