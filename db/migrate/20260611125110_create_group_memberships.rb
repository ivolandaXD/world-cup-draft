class CreateGroupMemberships < ActiveRecord::Migration[8.1]
  def change
    create_table :group_memberships do |t|
      t.references :tournament_group, null: false, foreign_key: true
      t.references :room_player, null: false, foreign_key: true, index: { unique: true }

      t.timestamps
    end
  end
end
