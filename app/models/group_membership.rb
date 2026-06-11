class GroupMembership < ApplicationRecord
  belongs_to :tournament_group
  belongs_to :room_player

  validates :tournament_group, presence: true
  validates :room_player, presence: true, uniqueness: true
  validate :group_has_capacity, on: :create

  private

  def group_has_capacity
    return unless tournament_group

    if tournament_group.group_memberships.where.not(id: id).count >= 4
      errors.add(:base, "O grupo já possui 4 participantes.")
    end
  end
end
