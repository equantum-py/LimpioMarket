class CreateMediaAssets < ActiveRecord::Migration[8.1]
  def change
    create_table :media_assets do |t|
      t.string :name, null: false
      t.string :alt_text, null: false, default: ""
      t.string :checksum, null: false
      t.references :uploaded_by, foreign_key: {to_table: :users}
      t.timestamps
    end
    add_index :media_assets, :checksum, unique: true
  end
end
