class AddDraftPositionIndexToRoomPlayers < ActiveRecord::Migration[8.1]
  def change
    add_index :room_players, [ :room_id, :draft_position ], unique: true, where: "draft_position IS NOT NULL"
  end
end
