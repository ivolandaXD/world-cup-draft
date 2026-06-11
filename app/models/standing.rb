class Standing < ApplicationRecord
  belongs_to :tournament_group
  belongs_to :room_player

  validates :tournament_group, presence: true
  validates :room_player, presence: true, uniqueness: { scope: :tournament_group_id }
  validates :played, :wins, :draws, :losses, :goals_for, :goals_against, :points,
    numericality: { only_integer: true, greater_than_or_equal_to: 0 }
  validates :goal_difference, numericality: { only_integer: true }
end
