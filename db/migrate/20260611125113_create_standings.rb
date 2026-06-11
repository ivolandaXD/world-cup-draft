class CreateStandings < ActiveRecord::Migration[8.1]
  def change
    create_table :standings do |t|
      t.references :tournament_group, null: false, foreign_key: true
      t.references :room_player, null: false, foreign_key: true
      t.integer :played, null: false, default: 0
      t.integer :wins, null: false, default: 0
      t.integer :draws, null: false, default: 0
      t.integer :losses, null: false, default: 0
      t.integer :goals_for, null: false, default: 0
      t.integer :goals_against, null: false, default: 0
      t.integer :goal_difference, null: false, default: 0
      t.integer :points, null: false, default: 0

      t.timestamps
    end

    add_index :standings, [ :tournament_group_id, :room_player_id ], unique: true
  end
end
