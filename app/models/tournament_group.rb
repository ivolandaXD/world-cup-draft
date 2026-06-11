class TournamentGroup < ApplicationRecord
  belongs_to :tournament

  has_many :group_memberships, dependent: :destroy
  has_many :room_players, through: :group_memberships
  has_many :standings, dependent: :destroy
  has_many :matches, dependent: :destroy

  validates :name, presence: true, uniqueness: { scope: :tournament_id }

  def ordered_members
    group_memberships.includes(:room_player).order(:id).map(&:room_player)
  end
end
