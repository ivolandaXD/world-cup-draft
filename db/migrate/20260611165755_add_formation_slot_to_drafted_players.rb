class AddFormationSlotToDraftedPlayers < ActiveRecord::Migration[8.1]
  def change
    add_column :drafted_players, :formation_slot, :string
    add_index :drafted_players, [ :room_player_id, :formation_slot ],
      unique: true,
      name: "index_drafted_players_on_room_player_and_formation_slot"
  end
end
