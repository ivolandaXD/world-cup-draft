class ApplicationController < ActionController::Base
  allow_browser versions: :modern

  stale_when_importmap_changes

  helper_method :current_room_player

  rescue_from ActiveRecord::RecordNotFound, with: :handle_record_not_found

  private

  def current_room_player
    return @current_room_player if defined?(@current_room_player)

    player = RoomPlayer.find_by(id: session[:room_player_id])
    session.delete(:room_player_id) if session[:room_player_id].present? && player.nil?
    @current_room_player = player
  end

  def handle_record_not_found
    redirect_to root_path, alert: "Recurso não encontrado."
  end
end
