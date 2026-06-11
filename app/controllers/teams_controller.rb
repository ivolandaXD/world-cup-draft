class TeamsController < ApplicationController
  include RoomScoped

  before_action :set_room
  before_action :require_room_membership!

  def index
    unless @room.draft_completed? || @room.tournament? || @room.tournament_completed?
      redirect_to draft_room_path(@room.code), alert: "Os elencos ficam disponíveis após o draft."
      return
    end

    @current_room_player = current_room_player
    @participants = @room.room_players.includes(drafted_players: :football_player).order(:draft_position)
  end

end
