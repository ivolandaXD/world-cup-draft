class Room < ApplicationRecord
  STATUSES = %w[waiting formation_selection ready_for_draft drafting draft_completed tournament tournament_completed].freeze
  PICK_TIMES = (Rails.env.test? ? [ 1, 20, 40, 60 ] : [ 20, 40, 60 ]).freeze
  FULL_TOURNAMENT_SIZE = 32
  TOURNAMENT_SIZE = (Rails.env.test? ? 4 : 32)
  TOTAL_TURNS = TOURNAMENT_SIZE * 6
  TOTAL_DRAFT_PICKS = 352

  belongs_to :current_room_player, class_name: "RoomPlayer", optional: true

  has_many :room_players, dependent: :destroy
  has_many :human_players, -> { human }, class_name: "RoomPlayer"
  has_many :drafted_players, dependent: :destroy
  has_one :tournament, dependent: :destroy

  has_secure_password validations: false

  enum :status, {
    waiting: "waiting",
    formation_selection: "formation_selection",
    ready_for_draft: "ready_for_draft",
    drafting: "drafting",
    draft_completed: "draft_completed",
    tournament: "tournament",
    tournament_completed: "tournament_completed"
  }, validate: true

  validates :name, presence: true
  validates :code, presence: true, uniqueness: { case_sensitive: false }
  validates :max_human_players, presence: true,
    numericality: { only_integer: true, greater_than_or_equal_to: 2, less_than_or_equal_to: 8 }
  validates :pick_time_seconds, presence: true, inclusion: { in: PICK_TIMES }
  validates :status, presence: true, inclusion: { in: STATUSES }

  after_update_commit :broadcast_lobby_status, if: :saved_change_to_status?

  def private_room?
    password_digest.present?
  end

  def public_room?
    !private_room?
  end

  def human_count
    human_players.count
  end

  def full?
    human_count >= max_human_players
  end

  def bots_needed
    TOURNAMENT_SIZE - human_count
  end

  def host
    room_players.find_by(is_host: true)
  end

  def all_humans_selected_formation?
    human_count.positive? && !human_players.where(formation: nil).exists?
  end

  def broadcast_formation_updates
    broadcast_replace_to(
      [ self, :formation ],
      target: "formation_status",
      partial: "rooms/formation_status",
      locals: { room: self }
    )
    broadcast_replace_to(
      [ self, :formation ],
      target: "formation_room_message",
      partial: "rooms/formation_room_message",
      locals: { room: self }
    )
    human_players.find_each do |human|
      broadcast_replace_to(
        [ self, :formation, human ],
        target: "formation_draft_actions",
        partial: "rooms/formation_draft_actions",
        locals: { room: self, current_room_player: human }
      )
    end
  end

  def broadcast_draft_updates
    broadcast_update_to(
      [ self, :draft ],
      target: "draft_status",
      partial: "drafts/draft_status",
      locals: { room: self, current_room_player: nil }
    )
  end

  def broadcast_draft_turn_change(previous_picker: nil, next_picker:)
    broadcast_draft_updates
    broadcast_draft_picker_forms(next_picker: next_picker)
  end

  def broadcast_draft_picker_forms(next_picker:)
    human_players.find_each do |human|
      interactive = next_picker&.human? && human.id == next_picker.id

      if interactive
        broadcast_update_to(
          [ self, :draft, human ],
          target: "draft_picker_form",
          partial: "drafts/picker_form",
          locals: { room: self, current_room_player: human }
        )
        broadcast_update_to(
          [ self, :draft, human ],
          target: "draft_board",
          partial: "drafts/draft_board_empty"
        )
      else
        broadcast_update_to(
          [ self, :draft, human ],
          target: "draft_picker_form",
          partial: "drafts/picker_form_waiting",
          locals: { picker: next_picker }
        )
        broadcast_update_to(
          [ self, :draft, human ],
          target: "draft_board",
          partial: "drafts/draft_board",
          locals: { room: self, current_room_player: human }
        )
      end

      broadcast_update_to(
        [ self, :draft, human ],
        target: "current_roster",
        partial: "drafts/current_roster",
        locals: { room: self, current_room_player: human }
      )
    end
  end

  def broadcast_draft_roster(room_player)
    broadcast_update_to(
      [ self, :draft, room_player ],
      target: "current_roster",
      partial: "drafts/current_roster",
      locals: { room: self, current_room_player: room_player }
    )
  end

  def broadcast_tournament_lobby
    tournament&.broadcast_tournament_updates
  end

  private

  def broadcast_lobby_status
    broadcast_formation_updates if formation_selection? || ready_for_draft? || drafting? || draft_completed?
    broadcast_tournament_lobby if tournament? || tournament_completed?
    broadcast_replace_to(
      [ self, :lobby ],
      target: "lobby_stats",
      partial: "rooms/lobby_stats",
      locals: { room: self }
    )
    broadcast_replace_to(
      [ self, :lobby ],
      target: "lobby_status_message",
      partial: "rooms/lobby_status_message",
      locals: { room: self }
    )
    broadcast_replace_to(
      [ self, :lobby ],
      target: "lobby_actions",
      partial: "rooms/lobby_actions",
      locals: { room: self, current_room_player: nil }
    )
  end
end
