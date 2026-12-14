class AddCategoryHierarchy < ActiveRecord::Migration[8.1]
  def change
    add_reference :categories, :parent, foreign_key: { to_table: :categories }, index: true
    add_column :categories, :position, :integer, null: false, default: 0
    add_column :categories, :active, :boolean, null: false, default: true
    add_check_constraint :categories, "position >= 0", name: "nonnegative_category_position"
    add_check_constraint :categories, "parent_id IS NULL OR parent_id <> id", name: "category_cannot_parent_itself"
  end
end
