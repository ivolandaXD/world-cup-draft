class MatchEvent < ApplicationRecord
  EVENT_TYPES = %w[goal].freeze

  belongs_to :match
  belongs_to :room_player
  belongs_to :football_player

  validates :minute, presence: true, numericality: { only_integer: true, in: 1..90 }
  validates :event_type, presence: true, inclusion: { in: EVENT_TYPES }
end
