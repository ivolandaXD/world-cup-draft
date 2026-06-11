class BotPickJob < ApplicationJob
  queue_as :default

  def perform(room_id, expected_turn_number)
    room = Room.find_by(id: room_id)
    return unless room

    BotPickService.call(room: room, expected_turn_number: expected_turn_number)
  end
end
