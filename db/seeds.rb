# frozen_string_literal: true

# Load historical World Cup players for the draft pool.
# Idempotent: safe to run multiple times with `bin/rails db:seed`.
# Production-safe: only upserts FootballPlayer rows; does not delete rooms, drafts, or tournaments.
#
# To add players, edit `db/seeds/football_players_world_cup_100_teams_seed.rb` and run the seed again.
# Each entry is a specific player version (name + World Cup year + position + overall).

require_relative "seeds/football_players"

puts "Seeding football players..."
result = FootballPlayersSeed.seed!

puts "Football players seed complete."
puts "  Created: #{result[:created]}"
puts "  Updated: #{result[:updated]}"
puts "  Total:   #{result[:total]}"
puts "  GK:  #{FootballPlayer.goalkeepers.count}"
puts "  DEF: #{FootballPlayer.defenders.count}"
puts "  MID: #{FootballPlayer.midfielders.count}"
puts "  ATT: #{FootballPlayer.attackers.count}"
