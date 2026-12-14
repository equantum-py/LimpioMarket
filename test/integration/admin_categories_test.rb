require "test_helper"

class AdminCategoriesTest < ActionDispatch::IntegrationTest
  include Devise::Test::IntegrationHelpers

  setup do
    @admin = User.create!(email: "categories-admin@example.test", password: "password123", role: :super_admin)
    @seller = User.create!(email: "categories-seller@example.test", password: "password123", role: :seller)
  end

  test "only admin creates and edits categories" do
    sign_in @seller
    get admin_categories_path
    assert_response :forbidden
    post admin_categories_path, params: { category: { name: "Prohibida" } }
    assert_response :forbidden
    assert_not Category.exists?(name: "Prohibida")

    sign_in @admin
    assert_difference "Category.count", 1 do
      post admin_categories_path, params: { category: { name: "Electrónica", position: 2 } }
    end
    category = Category.find_by!(name: "Electrónica")
    assert_redirected_to admin_categories_path
    patch admin_category_path(category), params: { category: { name: "Tecnología", active: false } }
    assert_redirected_to admin_categories_path
    assert_equal "Tecnología", category.reload.name
    assert_not category.active?
  end

  test "hierarchy prohibits cycles and protected category deletion" do
    sign_in @admin
    parent = Category.create!(name: "Hogar")
    child = Category.create!(name: "Cocina", parent: parent)
    patch admin_category_path(parent), params: { category: { parent_id: child.id } }
    assert_response :unprocessable_entity
    assert_nil parent.reload.parent_id
    delete admin_category_path(parent)
    assert_redirected_to admin_categories_path
    assert Category.exists?(parent.id)
    delete admin_category_path(child)
    assert_redirected_to admin_categories_path
    assert_not Category.exists?(child.id)
  end

  test "hidden categories do not appear in marketplace" do
    MarketplaceContent.create!(key: "preopening_mode", title: "Modo preapertura", active: false)
    Category.create!(name: "Oculta", active: false)
    Category.create!(name: "Visible", active: true)
    get root_path
    assert_response :success
    assert_select ".category", text: /Visible/
    assert_select ".category", text: /Oculta/, count: 0
  end
end
