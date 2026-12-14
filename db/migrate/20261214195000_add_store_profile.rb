class AddStoreProfile < ActiveRecord::Migration[8.1]
  def change
    add_column :stores, :description, :text
    add_column :stores, :address, :string
    add_column :stores, :opening_hours, :string
    add_column :stores, :contact, :string
  end
end
