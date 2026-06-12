class AddHideDraftOverallToRooms < ActiveRecord::Migration[8.1]
  def change
    add_column :rooms, :hide_draft_overall, :boolean, default: false, null: false
  end
end
