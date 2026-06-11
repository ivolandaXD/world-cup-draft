module GameFlowHelper
  PHASES = [
    { key: "lobby", label: "Lobby" },
    { key: "formation", label: "Formação" },
    { key: "draft", label: "Draft" },
    { key: "tournament", label: "Copa" },
    { key: "result", label: "Resultado" }
  ].freeze

  def current_game_phase(room)
    case room.status
    when "waiting" then "lobby"
    when "formation_selection", "ready_for_draft" then "formation"
    when "drafting", "draft_completed" then "draft"
    when "tournament" then "tournament"
    when "tournament_completed" then "result"
    else "lobby"
    end
  end

  def phase_status_message(room, current_room_player: nil)
    case room.status
    when "waiting"
      current_room_player&.is_host? ? "Inicie a partida quando todos estiverem no lobby." : "Aguardando o criador da sala iniciar."
    when "formation_selection"
      current_room_player&.formation_selected? ? "Aguardando outros jogadores escolherem formação." : "Escolha sua formação para continuar."
    when "ready_for_draft"
      current_room_player&.is_host? ? "Todos escolheram formação. Inicie o draft." : "Aguardando o host iniciar o draft."
    when "drafting"
      "Draft em andamento."
    when "draft_completed"
      "Draft concluído. A Copa já pode começar."
    when "tournament"
      "Copa em andamento."
    when "tournament_completed"
      "Resultado final disponível."
    else
      ""
    end
  end
end
