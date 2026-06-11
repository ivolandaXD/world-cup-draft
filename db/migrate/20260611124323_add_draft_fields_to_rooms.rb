class AddDraftFieldsToRooms < ActiveRecord::Migration[8.1]
  def change
    change_table :rooms, bulk: true do |t|
      t.integer :current_draft_round
      t.integer :current_pick_number
      t.bigint :current_room_player_id
      t.datetime :draft_started_at
      t.datetime :draft_completed_at
      t.datetime :current_pick_started_at
      t.datetime :current_pick_expires_at
    end

    add_index :rooms, :current_room_player_id
    add_foreign_key :rooms, :room_players, column: :current_room_player_id
  end
end
