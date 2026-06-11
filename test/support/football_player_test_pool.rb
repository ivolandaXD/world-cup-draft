require_relative "../../db/seeds/football_players"

module FootballPlayerTestPool
  MINIMUM_COUNT = 390

  def self.ensure!
    return if defined?(@ensured) && @ensured && FootballPlayer.count >= MINIMUM_COUNT

    DraftedPlayer.delete_all
    FootballPlayer.delete_all
    FootballPlayersSeed.seed!
    DraftCompletedRoomHelper.reset_position_player_pool!
    @ensured = true
  end
end
