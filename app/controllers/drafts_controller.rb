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

  def sync
    @current_room_player = current_room_player
    @room = Room.includes(room_players: { drafted_players: :football_player }).find(@room.id)
    try_expire_turn_if_due!
    @room.reload
    @picker = DraftService.current_picker(@room) if @room.drafting?

    if @room.draft_completed? || @room.tournament? || @room.tournament_completed?
      render turbo_stream: turbo_stream.action(:redirect, tournament_room_path(@room.code))
      return
    end

    render turbo_stream: draft_sync_streams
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
      football_player_ids: pick_params[:football_player_ids],
      picks: pick_params[:picks]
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

  def expire_turn
    result = DraftService.process_turn_timeout(
      room: @room,
      expected_turn_number: params.require(:turn_number).to_i
    )

    head result.success? ? :ok : :no_content
  end

  private

  def draft_sync_streams
    picker = @picker
    interactive_pick = @room.drafting? && picker&.human? && picker.id == @current_room_player&.id

    streams = [
      turbo_stream.update(
        "draft_status",
        partial: "drafts/draft_status",
        locals: { room: @room, current_room_player: @current_room_player }
      )
    ]

    unless interactive_pick
      streams << turbo_stream.update(
        "draft_board",
        partial: "drafts/draft_board",
        locals: { room: @room, current_room_player: @current_room_player }
      )
    end

    # Durante a escolha, não substituir formulário — quebra checkboxes marcados.
    unless interactive_pick
      streams << turbo_stream.update(
        "draft_picker_form",
        partial: "drafts/picker_form_waiting",
        locals: { picker: picker }
      )
      streams << turbo_stream.update(
        "current_roster",
        partial: "drafts/current_roster",
        locals: { room: @room, current_room_player: @current_room_player }
      )
    end

    streams
  end

  def try_expire_turn_if_due!
    return unless @room.drafting?
    return if @room.current_pick_expires_at.blank?
    return unless @room.current_pick_expires_at <= Time.current
    return if DraftService.turn_completed?(@room)

    DraftService.process_turn_timeout(
      room: @room,
      expected_turn_number: @room.current_pick_number
    )
  end

  def pick_params
    params.permit(football_player_ids: [], picks: [ :football_player_id, :formation_slot ])
  end
end
