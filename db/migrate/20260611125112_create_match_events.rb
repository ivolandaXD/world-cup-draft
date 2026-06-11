class CreateMatchEvents < ActiveRecord::Migration[8.1]
  def change
    create_table :match_events do |t|
      t.references :match, null: false, foreign_key: true
      t.references :room_player, null: false, foreign_key: true
      t.references :football_player, null: false, foreign_key: true
      t.integer :minute, null: false
      t.string :event_type, null: false

      t.timestamps
    end
  end
end
