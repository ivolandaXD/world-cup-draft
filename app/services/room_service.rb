class RoomService
  class << self
    def create_room(params)
      room = nil
      room_player = nil

      ActiveRecord::Base.transaction do
        room = Room.new(
          name: params[:name],
          code: generate_unique_code,
          status: :waiting,
          max_human_players: params[:max_human_players],
          pick_time_seconds: params[:pick_time_seconds],
          password: params[:password].presence,
          hide_draft_overall: ActiveModel::Type::Boolean.new.cast(params[:hide_draft_overall] || false)
        )

        room.save!

        room_player = room.room_players.create!(
          name: params[:player_name],
          kind: :human,
          is_host: true
        )
      end

      ServiceResult.success(room_player)
    rescue ActiveRecord::RecordInvalid => e
      ServiceResult.failure(e.record.errors.full_messages.to_sentence, record: e.record)
    end

    def join_room(code:, player_name:, password: nil)
      room = Room.find_by("UPPER(code) = ?", code.to_s.upcase.strip)
      return ServiceResult.failure("Código da sala inválido.") unless room
      return ServiceResult.failure("A partida já foi iniciada.") unless room.waiting?
      return ServiceResult.failure("A sala já está cheia.") if room.full?

      if room.private_room? && !room.authenticate(password.to_s)
        return ServiceResult.failure("Senha incorreta.")
      end

      room_player = room.room_players.create!(
        name: player_name,
        kind: :human,
        is_host: false
      )

      ServiceResult.success(room_player)
    rescue ActiveRecord::RecordInvalid => e
      ServiceResult.failure(e.record.errors.full_messages.to_sentence, record: e.record)
    end

    def start_room(room:, current_room_player:)
      return ServiceResult.failure("Apenas o criador da sala pode iniciar a partida.") unless current_room_player&.is_host?
      return ServiceResult.failure("A partida já foi iniciada.") unless room.waiting?

      room.update!(status: :formation_selection, started_at: Time.current)

      ServiceResult.success(room)
    rescue ActiveRecord::RecordInvalid => e
      ServiceResult.failure(e.record.errors.full_messages.to_sentence, record: e.record)
    end

    private

    def generate_unique_code
      loop do
        code = SecureRandom.alphanumeric(6).upcase
        break code unless Room.exists?(code: code)
      end
    end
  end
end
