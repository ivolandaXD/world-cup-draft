class AddPublicSlugToTournaments < ActiveRecord::Migration[8.1]
  def change
    add_column :tournaments, :public_slug, :string
    add_index :tournaments, :public_slug, unique: true
  end
end
