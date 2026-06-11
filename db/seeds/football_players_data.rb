# frozen_string_literal: true

require_relative "football_players_world_cup_100_teams_seed"

module FootballPlayersSeedData
  module_function

  def build
    FootballPlayersWorldCup100TeamsSeed::PLAYERS.map do |row|
      row.transform_keys(&:to_sym)
    end
  end
end
