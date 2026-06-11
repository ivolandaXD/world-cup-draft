# Visual formation slots on the pitch (GOL, VOL, MC, MEI, etc.).
# Each slot maps to a draft position group: GK, DEF, MID, or ATT.
class FormationLayoutService
  Slot = Data.define(:key, :label, :position, :top, :left)

  BOX_SCORE_ORDER = {
    "4-3-3" => %w[gol ld zag_r zag_l le vol mc mei pd ca pe],
    "4-4-2" => %w[gol ld zag_r zag_l le md_r md_c md_l mei_r ca_r ca_l],
    "3-5-2" => %w[gol zag_l zag_c zag_r ala_l vol mc mei ala_r ca_l ca_r],
    "4-2-3-1" => %w[gol ld zag_r zag_l le vol_l vol_r mei_l mc mei_r ca]
  }.freeze

  LAYOUTS = {
    "4-3-3" => [
      Slot.new(key: "gol", label: "GOL", position: "GK", top: 88, left: 50),
      Slot.new(key: "ld", label: "LD", position: "DEF", top: 62, left: 88),
      Slot.new(key: "zag_r", label: "ZAG", position: "DEF", top: 68, left: 62),
      Slot.new(key: "zag_l", label: "ZAG", position: "DEF", top: 68, left: 38),
      Slot.new(key: "le", label: "LE", position: "DEF", top: 62, left: 12),
      Slot.new(key: "mc", label: "MC", position: "MID", top: 35, left: 75),
      Slot.new(key: "vol", label: "VOL", position: "MID", top: 40, left: 50),
      Slot.new(key: "mei", label: "MEI", position: "MID", top: 35, left: 25),
      Slot.new(key: "pd", label: "PD", position: "ATT", top: 12, left: 85),
      Slot.new(key: "ca", label: "CA", position: "ATT", top: 10, left: 50),
      Slot.new(key: "pe", label: "PE", position: "ATT", top: 12, left: 15)
    ],
    "4-4-2" => [
      Slot.new(key: "gol", label: "GOL", position: "GK", top: 88, left: 50),
      Slot.new(key: "ld", label: "LD", position: "DEF", top: 62, left: 88),
      Slot.new(key: "zag_r", label: "ZAG", position: "DEF", top: 68, left: 62),
      Slot.new(key: "zag_l", label: "ZAG", position: "DEF", top: 68, left: 38),
      Slot.new(key: "le", label: "LE", position: "DEF", top: 62, left: 12),
      Slot.new(key: "md_r", label: "MC", position: "MID", top: 38, left: 78),
      Slot.new(key: "md_c", label: "MC", position: "MID", top: 42, left: 50),
      Slot.new(key: "md_l", label: "MC", position: "MID", top: 38, left: 22),
      Slot.new(key: "mei_r", label: "MEI", position: "MID", top: 32, left: 65),
      Slot.new(key: "ca_r", label: "CA", position: "ATT", top: 12, left: 62),
      Slot.new(key: "ca_l", label: "CA", position: "ATT", top: 12, left: 38)
    ],
    "3-5-2" => [
      Slot.new(key: "gol", label: "GOL", position: "GK", top: 88, left: 50),
      Slot.new(key: "zag_c", label: "ZAG", position: "DEF", top: 68, left: 50),
      Slot.new(key: "zag_r", label: "ZAG", position: "DEF", top: 68, left: 72),
      Slot.new(key: "zag_l", label: "ZAG", position: "DEF", top: 68, left: 28),
      Slot.new(key: "ala_r", label: "MC", position: "MID", top: 40, left: 88),
      Slot.new(key: "vol", label: "VOL", position: "MID", top: 42, left: 50),
      Slot.new(key: "mc", label: "MC", position: "MID", top: 38, left: 50),
      Slot.new(key: "mei", label: "MEI", position: "MID", top: 32, left: 50),
      Slot.new(key: "ala_l", label: "MC", position: "MID", top: 40, left: 12),
      Slot.new(key: "ca_r", label: "CA", position: "ATT", top: 12, left: 62),
      Slot.new(key: "ca_l", label: "CA", position: "ATT", top: 12, left: 38)
    ],
    "4-2-3-1" => [
      Slot.new(key: "gol", label: "GOL", position: "GK", top: 88, left: 50),
      Slot.new(key: "ld", label: "LD", position: "DEF", top: 62, left: 88),
      Slot.new(key: "zag_r", label: "ZAG", position: "DEF", top: 68, left: 62),
      Slot.new(key: "zag_l", label: "ZAG", position: "DEF", top: 68, left: 38),
      Slot.new(key: "le", label: "LE", position: "DEF", top: 62, left: 12),
      Slot.new(key: "vol_r", label: "VOL", position: "MID", top: 48, left: 58),
      Slot.new(key: "vol_l", label: "VOL", position: "MID", top: 48, left: 42),
      Slot.new(key: "mei_r", label: "MEI", position: "MID", top: 28, left: 78),
      Slot.new(key: "mc", label: "MC", position: "MID", top: 28, left: 50),
      Slot.new(key: "mei_l", label: "MEI", position: "MID", top: 28, left: 22),
      Slot.new(key: "ca", label: "CA", position: "ATT", top: 10, left: 50)
    ]
  }.freeze

  class << self
    def slots_for(formation)
      LAYOUTS.fetch(formation, [])
    end

    def box_score_slots_for(formation)
      order = BOX_SCORE_ORDER.fetch(formation, slots_for(formation).map(&:key))
      by_key = slots_for(formation).index_by(&:key)
      order.filter_map { |key| by_key[key] }
    end

    def slot_for(formation, key)
      slots_for(formation).find { |s| s.key == key.to_s }
    end

    def occupied_slot_keys(room_player)
      room_player.drafted_players.where.not(formation_slot: nil).pluck(:formation_slot)
    end

    def available_slots(room_player)
      occupied = occupied_slot_keys(room_player).to_set
      slots_for(room_player.formation).reject { |s| occupied.include?(s.key) }
    end

    def slot_accepts_player?(formation, slot_key, football_player)
      slot = slot_for(formation, slot_key)
      slot && slot.position == football_player.position
    end

    def assign_slots(room_player, football_players, slot_keys: nil, random: false)
      available = available_slots(room_player)
      assignments = []

      Array(football_players).each_with_index do |player, index|
        chosen_key = slot_keys&.[](index)
        slot = if chosen_key
          slot_for(room_player.formation, chosen_key)
        elsif random
          compatible = available.select { |s| s.position == player.position }
          slot = compatible.sample
        else
          available.find { |s| s.position == player.position }
        end

        return nil unless slot
        return nil unless slot.position == player.position
        return nil if assignments.any? { |a| a[:formation_slot] == slot.key }

        available.reject! { |s| s.key == slot.key }
        assignments << { football_player: player, formation_slot: slot.key }
      end

      assignments
    end
  end
end
