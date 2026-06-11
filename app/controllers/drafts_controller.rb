class DraftsController < ApplicationController
  include RoomScoped

  before_action :set_room
  before_action :require_room_membership!

  def show
    @current_room_player = current_room_player
    @room = Room.includes(room_players: { drafted_players: :football_player }).find(@room.id)

    if @room.waiting? || @room.formation_selection? || @room.ready_for_draft?
      redirect_to formation_room_path(@room.code), alert: "O draft ainda não começou."
      return
    end

    if @room.draft_completed? || @room.tournament? || @room.tournament_completed?
      redirect_to tournament_room_path(@room.code), notice: "O draft foi concluído."
    end
  end

  def start
    result = DraftService.start_draft(room: @room, current_room_player: current_room_player)

    if result.success?
      redirect_to draft_room_path(@room.code), notice: "Draft iniciado!"
    else
      redirect_to formation_room_path(@room.code), alert: result.error
    end
  end

  def pick
    result = DraftService.pick_players(
      room: @room,
      room_player: current_room_player,
      football_player_ids: pick_params[:football_player_ids]
    )

    if result.success?
      redirect_to draft_room_path(@room.code), notice: "Escolha confirmada."
    else
      @current_room_player = current_room_player
      @room = Room.includes(room_players: { drafted_players: :football_player }).find(@room.id)
      flash.now[:alert] = result.error
      render :show, status: :unprocessable_entity
    end
  end

  private

  def pick_params
    params.permit(football_player_ids: [])
  end
end
