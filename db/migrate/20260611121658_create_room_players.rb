class CreateRoomPlayers < ActiveRecord::Migration[8.1]
  def change
    create_table :room_players do |t|
      t.references :room, null: false, foreign_key: true
      t.string :name, null: false
      t.string :kind, null: false, default: "human"
      t.boolean :is_host, null: false, default: false
      t.string :formation
      t.integer :draft_position
      t.string :team_name

      t.timestamps
    end

    add_index :room_players, [ :room_id, :kind ]
  end
end
