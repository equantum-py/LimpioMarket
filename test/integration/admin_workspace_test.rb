require "test_helper"
class AdminWorkspaceTest < ActionDispatch::IntegrationTest
  include Devise::Test::IntegrationHelpers

  test "administration workspace has role-based navigation and real empty states" do
    admin = User.create!(email: "ui-admin@example.test", password: "password123", role: :super_admin)
    sign_in admin
    get admin_root_path
    assert_response :success
    assert_select ".workspace-sidebar"
    assert_select "a[href='#{admin_stores_path}']", text: /Comercios/
    assert_select "a[href='#{admin_users_path}']", text: /Usuarios/
    assert_select "a[href='#{seller_inventory_index_path}']", count: 0
    assert_select ".workspace-kpi", minimum: 8
    assert_select ".workspace-nav-caption", text: "GENERAL"
    assert_select ".workspace-nav-caption", text: "COMERCIAL"
    assert_select ".workspace-nav-caption", text: "CATÁLOGO"
    assert_select ".workspace-nav-caption", text: "ADMINISTRACIÓN"
    assert_select "a[href='#{admin_users_path(role: "customer")}']", text: /Clientes/
  end

  test "seller only has store modules and user cannot access admin" do
    seller = User.create!(email: "ui-seller@example.test", password: "password123", role: :seller)
    sign_in seller
    get seller_root_path
    assert_response :success
    assert_select "a[href='#{seller_products_path}']", text: /Productos/
    assert_select "a[href='#{seller_inventory_index_path}']", text: /Inventario/
    assert_select "a[href='#{admin_users_path}']", count: 0
    get admin_root_path
    assert_response :forbidden
  end

  test "customer cannot access seller workspace" do
    buyer = User.create!(email: "ui-buyer@example.test", password: "password123")
    sign_in buyer
    get seller_root_path
    assert_response :forbidden
  end
end
