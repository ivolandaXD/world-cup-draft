module TournamentsHelper
  def tournament_stage_label(stage)
    TournamentService.stage_label(stage)
  end

  def knockout_stage_title(stage)
    {
      "round_of_16" => "Oitavas de final",
      "quarter_finals" => "Quartas de final",
      "semi_finals" => "Semifinal",
      "final" => "Final"
    }.fetch(stage, stage)
  end
end
