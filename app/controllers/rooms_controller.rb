class RoomsController < ApplicationController
  include RoomScoped

  before_action :set_room, only: [ :show, :start, :formation, :select_formation ]
  before_action :require_room_membership!, only: [ :show, :start, :formation, :select_formation ]
  before_action :require_formation_phase!, only: [ :formation, :select_formation ]

  def new
    @room = Room.new(max_human_players: 4, pick_time_seconds: 40)
  end

  def create
    result = RoomService.create_room(room_create_params)

    if result.success?
      session[:room_player_id] = result.record.id
      redirect_to room_path(result.record.room.code), notice: "Sala criada com sucesso."
    else
      @room = result.record.is_a?(Room) ? result.record : Room.new(room_create_params.except(:player_name))
      flash.now[:alert] = result.error
      render :new, status: :unprocessable_entity
    end
  end

  def join
  end

  def join_create
    result = RoomService.join_room(
      code: join_params[:code],
      player_name: join_params[:player_name],
      password: join_params[:password]
    )

    if result.success?
      session[:room_player_id] = result.record.id
      redirect_to room_path(result.record.room.code), notice: "Você entrou na sala."
    else
      flash.now[:alert] = result.error
      render :join, status: :unprocessable_entity
    end
  end

  def show
    @current_room_player = current_room_player
  end

  def start
    result = RoomService.start_room(room: @room, current_room_player: current_room_player)

    if result.success?
      redirect_to formation_room_path(@room.code), notice: "Partida iniciada! Escolha sua formação."
    else
      redirect_to room_path(@room.code), alert: result.error
    end
  end

  def formation
    @current_room_player = current_room_player
    @formations = FormationService.available_formations
  end

  def select_formation
    result = FormationService.select_formation(
      room: @room,
      room_player: current_room_player,
      formation: params[:formation]
    )

    if result.success?
      redirect_to formation_room_path(@room.code), notice: "Formação selecionada."
    else
      @current_room_player = current_room_player
      @formations = FormationService.available_formations
      flash.now[:alert] = result.error
      render :formation, status: :unprocessable_entity
    end
  end

  private


  def require_formation_phase!
    return if @room.formation_selection? || @room.ready_for_draft?

    redirect_to room_path(@room.code), alert: "A sala ainda não está na fase de escolha de formação."
  end

  def room_create_params
    params.require(:room).permit(:name, :player_name, :max_human_players, :pick_time_seconds, :password, :hide_draft_overall).to_h.symbolize_keys
  end

  def join_params
    params.permit(:code, :player_name, :password)
  end
end
