class BotPickService
  class << self
    def call(room:, expected_turn_number:)
      return ServiceResult.failure("O draft não está em andamento.") unless room.drafting?
      return ServiceResult.failure("Não é o turno esperado.") unless room.current_pick_number == expected_turn_number

      picker = DraftService.current_picker(room)
      return ServiceResult.failure("Nenhum jogador na vez.") unless picker
      return ServiceResult.failure("O jogador atual não é um bot.") unless picker.bot?
      return ServiceResult.failure("Turno já concluído.") if DraftService.turn_completed?(room)

      DraftService.auto_pick_current_turn(room: room)
    end
  end
end
