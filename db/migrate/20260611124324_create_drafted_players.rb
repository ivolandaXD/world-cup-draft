class CreateDraftedPlayers < ActiveRecord::Migration[8.1]
  def change
    create_table :drafted_players do |t|
      t.references :room, null: false, foreign_key: true
      t.references :room_player, null: false, foreign_key: true
      t.references :football_player, null: false, foreign_key: true
      t.integer :draft_round, null: false
      t.integer :pick_number, null: false
      t.integer :pick_position, null: false
      t.integer :turn_number, null: false
      t.boolean :auto_picked, null: false, default: false

      t.timestamps
    end

    add_index :drafted_players, [ :room_id, :football_player_id ], unique: true
    add_index :drafted_players, [ :room_id, :pick_number ], unique: true
    add_index :drafted_players, [ :room_id, :turn_number, :room_player_id, :pick_position ],
      unique: true, name: "index_drafted_players_on_room_turn_player_position"
  end
end
