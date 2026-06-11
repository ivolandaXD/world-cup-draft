class Tournament < ApplicationRecord
  STATUSES = %w[active completed].freeze
  STAGES = %w[
    group_round_1 group_round_2 group_round_3
    round_of_16 quarter_finals semi_finals final completed
  ].freeze
  GROUP_NAMES = %w[A B C D E F G H].freeze
  KNOCKOUT_STAGES = %w[round_of_16 quarter_finals semi_finals final].freeze

  belongs_to :room
  belongs_to :champion_room_player, class_name: "RoomPlayer", optional: true
  belongs_to :runner_up_room_player, class_name: "RoomPlayer", optional: true

  has_many :tournament_groups, dependent: :destroy
  has_many :group_memberships, through: :tournament_groups
  has_many :matches, dependent: :destroy
  has_many :standings, through: :tournament_groups

  validates :status, presence: true, inclusion: { in: STATUSES }
  validates :current_stage, presence: true, inclusion: { in: STAGES }
  validates :room_id, uniqueness: true
  validates :public_slug, uniqueness: true, allow_nil: true

  def final_match
    matches.for_stage("final").played.first
  end

  def active?
    status == "active"
  end

  def completed?
    status == "completed"
  end

  def broadcast_tournament_updates(current_room_player: nil)
    broadcast_replace_to(
      [ room, :tournament ],
      target: "tournament_status",
      partial: "tournaments/tournament_status",
      locals: { room: room, tournament: self, current_room_player: current_room_player }
    )
    broadcast_replace_to(
      [ room, :tournament ],
      target: "tournament_actions",
      partial: "tournaments/tournament_actions",
      locals: { room: room, tournament: self, current_room_player: current_room_player }
    )
    broadcast_replace_to(
      [ room, :tournament ],
      target: "tournament_content",
      partial: "tournaments/tournament_content",
      locals: { room: room, tournament: self }
    )
  end
end
