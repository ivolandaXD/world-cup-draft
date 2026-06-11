class AutoPickService
  class << self
    def call(room_player:, count:)
      selected = []
      taken_normalized = room_player.drafted_players.joins(:football_player).pluck("football_players.normalized_name")
      remaining = FormationService.remaining_positions(room_player)
      taken_in_room = DraftedPlayer.where(room_id: room_player.room_id).select(:football_player_id)

      count.times do
        needed_positions = remaining.select { |_, value| value.positive? }.keys
        break if needed_positions.empty?

        candidate = FootballPlayer.where(position: needed_positions)
          .where.not(id: taken_in_room)
          .where.not(normalized_name: taken_normalized)
          .order(overall: :desc, name: :asc)
          .first
        break unless candidate

        selected << candidate
        taken_normalized << candidate.normalized_name
        remaining[candidate.position] -= 1
      end

      selected
    end
  end
end
