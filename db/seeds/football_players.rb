# frozen_string_literal: true

require_relative "football_players_data"

module FootballPlayersSeed
  module_function

  def seed!
    rows = FootballPlayersSeedData.build
    created = 0
    updated = 0

    rows.each do |attrs|
      normalized_name = attrs[:normalized_name].presence || attrs[:name].to_s.parameterize(separator: "_")

      player = FootballPlayer.find_or_initialize_by(
        normalized_name: normalized_name,
        world_cup_year: attrs[:world_cup_year]
      )

      player.assign_attributes(
        name: attrs[:name],
        country: attrs[:country],
        position: attrs[:position].to_s.upcase,
        overall: attrs[:overall]
      )

      if player.new_record?
        player.save!
        created += 1
      elsif player.changed?
        player.save!
        updated += 1
      end
    end

    { created: created, updated: updated, total: FootballPlayer.count }
  end
end
