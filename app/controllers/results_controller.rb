class ResultsController < ApplicationController
  include RoomScoped

  before_action :set_room, only: :room_result
  before_action :set_tournament_from_room, only: :room_result
  before_action :require_room_membership!, only: :room_result
  before_action :set_public_tournament, only: :show

  def room_result
    unless @room.tournament_completed?
      redirect_to tournament_room_path(@room.code), alert: "O resultado ainda não está disponível."
      return
    end

    preload_tournament!(@tournament)
    ShareResultService.ensure_public_slug!(@tournament)
    @stats = StatisticsService.result_payload(tournament: @tournament.reload)
    @public_path = ShareResultService.public_result_path(@tournament)
    @current_room_player = current_room_player
  end

  def show
    preload_tournament!(@tournament)
    @stats = StatisticsService.result_payload(tournament: @tournament)
    @public_page = true
    render :show
  end

  private

  def set_tournament_from_room
    return if performed?

    @tournament = @room.tournament
  end

  def set_public_tournament
    @tournament = Tournament.find_by(public_slug: params[:slug])
    unless @tournament&.completed? && @tournament.room.tournament_completed?
      redirect_to root_path, alert: "Resultado não encontrado."
      return
    end

    @room = @tournament.room
    preload_tournament!(@tournament)
  end

  def preload_tournament!(tournament)
    @tournament = Tournament.includes(
      :champion_room_player,
      :runner_up_room_player,
      room: { room_players: { drafted_players: :football_player } },
      matches: [ :match_events, :home_room_player, :away_room_player, :winner_room_player ]
    ).find(tournament.id)
  end
end
