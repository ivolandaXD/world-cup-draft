module RoomScoped
  extend ActiveSupport::Concern

  private

  def set_room
    @room = Room.find_by("UPPER(code) = ?", params[:code].to_s.upcase)
    return if @room

    redirect_to root_path, alert: "Sala não encontrada. Verifique o código e tente novamente."
  end

  def require_room!
    set_room unless defined?(@room) && @room
    return if performed?

    yield if block_given?
  end

  def require_room_membership!
    return if performed?
    return if @room && current_room_player&.room_id == @room.id

    if @room
      redirect_to join_rooms_path(code: @room.code),
        alert: "Entre na sala para continuar. Sua sessão pode ter expirado."
    else
      redirect_to root_path, alert: "Sala não encontrada."
    end
  end
end
