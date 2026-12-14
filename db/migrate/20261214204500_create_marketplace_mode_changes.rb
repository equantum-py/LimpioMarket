class CreateMarketplaceModeChanges < ActiveRecord::Migration[8.1]
  def change
    create_table :marketplace_mode_changes do |t|
      t.references :user, null: false, foreign_key: true
      t.boolean :enabled, null: false
      t.boolean :previous_enabled, null: false
      t.datetime :created_at, null: false
    end
    add_index :marketplace_mode_changes, :created_at
  end
end
