class CreateFootballPlayers < ActiveRecord::Migration[8.1]
  def change
    create_table :football_players do |t|
      t.string :name, null: false
      t.string :normalized_name, null: false
      t.string :country, null: false
      t.integer :world_cup_year, null: false
      t.string :position, null: false
      t.integer :overall, null: false

      t.timestamps
    end

    add_index :football_players, :normalized_name
    add_index :football_players, :country
    add_index :football_players, :world_cup_year
    add_index :football_players, :position
    add_index :football_players, :overall
    add_index :football_players, [ :normalized_name, :world_cup_year ], unique: true
  end
end
