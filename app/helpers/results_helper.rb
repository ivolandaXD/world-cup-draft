module ResultsHelper
  def rank_group_label(group_key)
    StatisticsService::RANK_GROUPS.fetch(group_key.to_sym)[:label]
  end

  def campaign_result_label(result)
    {
      win: "Vitória",
      draw: "Empate",
      loss: "Derrota"
    }.fetch(result, result.to_s)
  end

  def player_summary(player)
    "#{player.name} — #{player.country}, #{player.world_cup_year} — #{player.overall}"
  end
end
