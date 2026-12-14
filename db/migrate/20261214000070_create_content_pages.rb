class CreateContentPages < ActiveRecord::Migration[8.1]
  def change
    create_table :content_pages do |t|
      t.string :title, null: false
      t.string :slug, null: false
      t.text :body
      t.string :seo_title
      t.string :meta_description
      t.boolean :published, null: false, default: false
      t.references :updated_by, foreign_key: { to_table: :users }
      t.timestamps
    end
    add_index :content_pages, :slug, unique: true
  end
end
