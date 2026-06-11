module CampaignHelper
  def campaign_match_events(match)
    match.match_events.includes(:football_player).order(:minute).map do |event|
      {
        minute: event.minute,
        scorer: event.football_player.name,
        team_id: event.room_player_id,
        side: event.room_player_id == match.home_room_player_id ? "home" : "away"
      }
    end
  end

  def campaign_match_stage_label(match)
    if match.group_stage?
      group_name = match.tournament_group&.name
      round = match.stage.to_s.delete_prefix("group_round_")
      parts = []
      parts << "Grupo #{group_name}" if group_name.present?
      parts << "Rodada #{round}" if round.present?
      parts.join(" · ").presence || "Fase de grupos"
    else
      CampaignService.match_header_label(match)
    end
  end

  def campaign_reveal_button_label(tournament)
    CampaignService.reveal_button_label(tournament)
  end

  def campaign_stage_label(stage)
    TournamentService.stage_label(stage)
  end

  def format_goal_difference(value)
    return "+0" if value.zero?

    value.positive? ? "+#{value}" : value.to_s
  end
end
