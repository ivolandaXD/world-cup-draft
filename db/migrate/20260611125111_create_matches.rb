class CreateMatches < ActiveRecord::Migration[8.1]
  def change
    create_table :matches do |t|
      t.references :tournament, null: false, foreign_key: true
      t.references :tournament_group, foreign_key: true
      t.string :stage, null: false
      t.integer :round_number, null: false
      t.integer :bracket_position
      t.integer :home_room_player_id, null: false
      t.integer :away_room_player_id, null: false
      t.integer :home_score
      t.integer :away_score
      t.integer :winner_room_player_id
      t.datetime :played_at

      t.timestamps
    end

    add_foreign_key :matches, :room_players, column: :home_room_player_id
    add_foreign_key :matches, :room_players, column: :away_room_player_id
    add_foreign_key :matches, :room_players, column: :winner_room_player_id
    add_index :matches, [ :tournament_id, :stage, :round_number ]
  end
end
