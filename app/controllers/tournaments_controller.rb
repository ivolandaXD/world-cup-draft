class TournamentsController < ApplicationController
  include RoomScoped

  before_action :set_room
  before_action :require_room_membership!

  def show
    @current_room_player = current_room_player
    @tournament = @room.tournament
    preload_tournament_associations if @tournament

    if @room.draft_completed? && @tournament.nil?
      return
    end

    unless @room.tournament? || @room.tournament_completed?
      redirect_to draft_room_path(@room.code), alert: "O torneio ainda não está disponível."
    end
  end

  def start
    unless current_room_player&.is_host?
      redirect_to tournament_room_path(@room.code), alert: "Apenas o criador da sala pode iniciar a Copa."
      return
    end

    result = TournamentService.create_for_room(room: @room)

    if result.success?
      redirect_to tournament_room_path(@room.code), notice: "Copa do Mundo iniciada!"
    else
      redirect_to tournament_room_path(@room.code), alert: result.error
    end
  end

  def advance
    unless current_room_player&.is_host?
      redirect_to tournament_room_path(@room.code), alert: "Apenas o criador da sala pode avançar a competição."
      return
    end

    tournament = @room.tournament
    unless tournament
      redirect_to tournament_room_path(@room.code), alert: "O torneio ainda não foi iniciado."
      return
    end

    result = TournamentService.advance!(tournament: tournament)

    if result.success?
      redirect_to tournament_room_path(@room.code), notice: "Etapa simulada: #{TournamentService.stage_label(result.record.current_stage)}"
    else
      redirect_to tournament_room_path(@room.code), alert: result.error
    end
  end

  private

  def preload_tournament_associations
    @tournament = Tournament.includes(
      tournament_groups: [ :standings, { matches: :match_events }, { group_memberships: :room_player } ],
      matches: [ :match_events, :home_room_player, :away_room_player, :winner_room_player ]
    ).find(@tournament.id)
  end
end
