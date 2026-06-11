class CreateTournaments < ActiveRecord::Migration[8.1]
  def change
    create_table :tournaments do |t|
      t.references :room, null: false, foreign_key: true, index: { unique: true }
      t.string :status, null: false
      t.string :current_stage, null: false
      t.integer :champion_room_player_id
      t.integer :runner_up_room_player_id
      t.datetime :started_at
      t.datetime :completed_at

      t.timestamps
    end

    add_foreign_key :tournaments, :room_players, column: :champion_room_player_id
    add_foreign_key :tournaments, :room_players, column: :runner_up_room_player_id
  end
end
