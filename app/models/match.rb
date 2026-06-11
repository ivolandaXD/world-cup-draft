class Match < ApplicationRecord
  STAGES = Tournament::STAGES.reject { |stage| stage == "completed" }.freeze
  GROUP_STAGES = %w[group_round_1 group_round_2 group_round_3].freeze

  belongs_to :tournament
  belongs_to :tournament_group, optional: true
  belongs_to :home_room_player, class_name: "RoomPlayer"
  belongs_to :away_room_player, class_name: "RoomPlayer"
  belongs_to :winner_room_player, class_name: "RoomPlayer", optional: true

  has_many :match_events, dependent: :destroy

  validates :stage, presence: true, inclusion: { in: STAGES }
  validates :round_number, presence: true, numericality: { only_integer: true, greater_than: 0 }
  validates :home_room_player_id, presence: true
  validates :away_room_player_id, presence: true
  validates :home_score, numericality: { only_integer: true, greater_than_or_equal_to: 0 }, allow_nil: true
  validates :away_score, numericality: { only_integer: true, greater_than_or_equal_to: 0 }, allow_nil: true
  validate :home_and_away_must_differ
  validate :group_stage_requires_group

  scope :played, -> { where.not(played_at: nil) }
  scope :unplayed, -> { where(played_at: nil) }
  scope :for_stage, ->(stage) { where(stage: stage) }

  def played?
    played_at.present?
  end

  def knockout?
    Tournament::KNOCKOUT_STAGES.include?(stage)
  end

  def group_stage?
    GROUP_STAGES.include?(stage)
  end

  def scoreline
    return "vs" unless played?

    "#{home_score} x #{away_score}"
  end

  private

  def home_and_away_must_differ
    return if home_room_player_id.blank? || away_room_player_id.blank?
    return if home_room_player_id != away_room_player_id

    errors.add(:away_room_player_id, "não pode ser o mesmo time da casa")
  end

  def group_stage_requires_group
    return unless group_stage?
    return if tournament_group_id.present?

    errors.add(:tournament_group_id, "é obrigatório na fase de grupos")
  end
end
