class RoomPlayer < ApplicationRecord
  KINDS = %w[human bot].freeze

  belongs_to :room
  has_many :drafted_players, dependent: :destroy
  has_many :group_memberships, dependent: :destroy
  has_many :tournament_groups, through: :group_memberships
  has_many :football_players, through: :drafted_players

  enum :kind, {
    human: "human",
    bot: "bot"
  }, validate: true

  FORMATIONS = FormationService::FORMATIONS.keys.freeze

  validates :name, presence: true
  validates :kind, presence: true, inclusion: { in: KINDS }
  validates :formation, inclusion: { in: FORMATIONS }, allow_nil: true
  validates :draft_position, uniqueness: { scope: :room_id }, allow_nil: true
  validate :only_one_host_per_room, if: :is_host?
  validate :room_has_capacity, on: :create, if: :human?

  before_validation :assign_team_name, on: :create

  after_create_commit :broadcast_lobby_players
  after_update_commit :broadcast_formation_selection, if: :saved_change_to_formation?

  def formation_selected?
    formation.present?
  end

  def team_overall
    return 0 if drafted_players.empty?

    drafted_players.joins(:football_player).average("football_players.overall").to_f.round(1)
  end

  def attack_rating
    rating_for_positions(%w[MID ATT])
  end

  def defense_rating
    rating_for_positions(%w[GK DEF])
  end

  def drafted_count
    drafted_players.count
  end

  private

  def rating_for_positions(positions)
    scope = drafted_players.joins(:football_player).where(football_players: { position: positions })
    return nil if scope.empty?

    scope.average("football_players.overall").to_f.round
  end

  def assign_team_name
    self.team_name ||= "#{name} FC"
  end

  def only_one_host_per_room
    return unless room.room_players.where(is_host: true).where.not(id: id).exists?

    errors.add(:is_host, "já existe um host nesta sala")
  end

  def room_has_capacity
    return unless room.full?

    errors.add(:base, "A sala já está cheia.")
  end

  def broadcast_formation_selection
    room.broadcast_formation_updates
  end

  def broadcast_lobby_players
    broadcast_replace_to(
      [ room, :lobby ],
      target: "players_list",
      partial: "rooms/players_list",
      locals: { room: room }
    )
    broadcast_replace_to(
      [ room, :lobby ],
      target: "lobby_stats",
      partial: "rooms/lobby_stats",
      locals: { room: room }
    )
  end
end
