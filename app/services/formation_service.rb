class FormationService
  FORMATIONS = {
    "4-3-3" => { "GK" => 1, "DEF" => 4, "MID" => 3, "ATT" => 3 },
    "4-4-2" => { "GK" => 1, "DEF" => 4, "MID" => 4, "ATT" => 2 },
    "3-5-2" => { "GK" => 1, "DEF" => 3, "MID" => 5, "ATT" => 2 },
    "4-2-3-1" => { "GK" => 1, "DEF" => 4, "MID" => 5, "ATT" => 1 }
  }.freeze

  class << self
    def available_formations
      FORMATIONS
    end

    def valid_formation?(formation)
      FORMATIONS.key?(formation)
    end

    def positions_for(formation)
      FORMATIONS[formation]
    end

    def remaining_positions(room_player)
      needed = positions_for(room_player.formation) || {}
      current = room_player.drafted_players.joins(:football_player).group("football_players.position").count

      needed.each_with_object({}) do |(position, required), remaining|
        remaining[position] = [ required - current.fetch(position, 0), 0 ].max
      end
    end

    def select_formation(room:, room_player:, formation:)
      return ServiceResult.failure("As formações já foram definidas.") if room.ready_for_draft?
      return ServiceResult.failure("A sala ainda não iniciou a escolha de formação.") unless room.formation_selection?
      return ServiceResult.failure("Jogador inválido.") unless room_player
      return ServiceResult.failure("Você não participa desta sala.") unless room_player.room_id == room.id
      return ServiceResult.failure("Apenas jogadores humanos podem escolher formação.") unless room_player.human?
      return ServiceResult.failure("Formação inválida.") unless valid_formation?(formation)

      ActiveRecord::Base.transaction do
        room_player.update!(formation: formation)

        if room.all_humans_selected_formation?
          room.update!(status: :ready_for_draft)
        end
      end

      ServiceResult.success(room_player)
    rescue ActiveRecord::RecordInvalid => e
      ServiceResult.failure(e.record.errors.full_messages.to_sentence, record: e.record)
    end
  end
end
