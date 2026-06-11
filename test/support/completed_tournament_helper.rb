module CompletedTournamentHelper
  def create_completed_tournament!
    build_completed_tournament!
  end

  alias_method :create_fresh_completed_tournament!, :create_completed_tournament!

  def build_completed_tournament!
    result = create_draft_completed_room!
    room = result.fetch(:room)
    tournament = TournamentService.create_for_room(room: room).record

    while tournament.reload.active?
      advance = TournamentService.advance!(tournament: tournament)
      raise advance.error unless advance.success?
    end

    {
      room: room.reload,
      tournament: tournament.reload,
      host: result.fetch(:host),
      guest: result.fetch(:guest)
    }
  end
end
