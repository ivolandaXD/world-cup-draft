class CreateRooms < ActiveRecord::Migration[8.1]
  def change
    create_table :rooms do |t|
      t.string :name, null: false
      t.string :code, null: false
      t.string :status, null: false, default: "waiting"
      t.integer :max_human_players, null: false
      t.integer :pick_time_seconds, null: false
      t.string :password_digest
      t.datetime :started_at
      t.datetime :finished_at

      t.timestamps
    end

    add_index :rooms, :code, unique: true
  end
end
