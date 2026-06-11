class PickTimeoutJob < ApplicationJob
  queue_as :default

  def perform(room_id, expected_turn_number)
    room = Room.find_by(id: room_id)
    return unless room&.drafting?
    return unless room.current_pick_number == expected_turn_number
    return if room.current_pick_expires_at.present? && room.current_pick_expires_at > Time.current
    return if DraftService.turn_completed?(room)

    DraftService.auto_pick_current_turn(room: room)
  end
end
