class PickTimeoutJob < ApplicationJob
  queue_as :default

  def perform(room_id, expected_turn_number)
    room = Room.find_by(id: room_id)
    return unless room

    DraftService.process_turn_timeout(room: room, expected_turn_number: expected_turn_number)
  end
end
