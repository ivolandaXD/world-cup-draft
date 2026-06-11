class DraftedPlayer < ApplicationRecord
  belongs_to :room
  belongs_to :room_player
  belongs_to :football_player

  validates :draft_round, presence: true, inclusion: { in: 1..6 }
  validates :pick_number, presence: true
  validates :pick_position, presence: true, inclusion: { in: 1..2 }
  validates :turn_number, presence: true
  validates :formation_slot, presence: true

  validate :room_player_belongs_to_room
  validate :max_eleven_players_per_room_player, on: :create
  validate :unique_normalized_name_in_roster, on: :create
  validate :position_limit_for_formation, on: :create
  validate :football_player_not_taken_in_room, on: :create
  validate :formation_slot_valid, on: :create
  validate :formation_slot_unique_per_roster, on: :create

  private

  def room_player_belongs_to_room
    return if room_player&.room_id == room_id

    errors.add(:room_player, "não pertence a esta sala")
  end

  def max_eleven_players_per_room_player
    return unless room_player
    return if room_player.drafted_players.where.not(id: id).count < 11

    errors.add(:base, "O elenco já possui 11 jogadores.")
  end

  def unique_normalized_name_in_roster
    return unless room_player && football_player

    if room_player.drafted_players.joins(:football_player)
        .where.not(id: id)
        .where(football_players: { normalized_name: football_player.normalized_name })
        .exists?
      errors.add(:football_player, "já existe outra versão deste atleta no elenco")
    end
  end

  def position_limit_for_formation
    return unless room_player&.formation && football_player

    remaining = FormationService.remaining_positions(room_player)
    needed = remaining[football_player.position].to_i
    return if needed.positive?

    errors.add(:football_player, "não é necessário para a formação atual")
  end

  def football_player_not_taken_in_room
    return unless room && football_player

    if DraftedPlayer.where(room_id: room_id, football_player_id: football_player_id).where.not(id: id).exists?
      errors.add(:football_player, "já foi escolhido nesta sala")
    end
  end

  def formation_slot_valid
    return unless room_player&.formation && formation_slot && football_player

    slot = FormationLayoutService.slot_for(room_player.formation, formation_slot)
    errors.add(:formation_slot, "não existe nesta formação") unless slot
    return unless slot

    if slot.position != football_player.position
      errors.add(:formation_slot, "não aceita jogadores #{football_player.position}")
    end
  end

  def formation_slot_unique_per_roster
    return unless room_player && formation_slot

    if room_player.drafted_players.where.not(id: id).where(formation_slot: formation_slot).exists?
      errors.add(:formation_slot, "já está ocupada no elenco")
    end
  end
end
