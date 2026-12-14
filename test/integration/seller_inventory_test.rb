require "test_helper"

class SellerInventoryTest < ActionDispatch::IntegrationTest
  include Devise::Test::IntegrationHelpers

  setup do
    @seller = User.create!(email: "inventory-seller@example.test", password: "password123", role: :seller)
    @foreign_seller = User.create!(email: "inventory-foreign@example.test", password: "password123", role: :seller)
    @store = Store.create!(name: "Inventory own", status: :approved)
    @foreign_store = Store.create!(name: "Inventory foreign", status: :approved)
    StoreMembership.create!(user: @seller, store: @store)
    StoreMembership.create!(user: @foreign_seller, store: @foreign_store)
    @category = Category.create!(name: "Inventory")
    @product = @store.products.create!(name: "Own item", category: @category)
    @variant = @product.product_variants.create!(sku: "OWN", price_pyg: 3500, stock: 3)
    @foreign_variant = @foreign_store.products.create!(name: "Other item", category: @category)
      .product_variants.create!(sku: "OTHER", price_pyg: 3500, stock: 2)
  end

  test "seller records positive and negative movements" do
    sign_in @seller
    assert_difference "InventoryMovement.count", 1 do
      patch seller_inventory_path(@variant), params: { adjustment: { delta: 5, reason: "restock" } }
    end
    assert_redirected_to seller_inventory_index_path
    assert_equal 8, @variant.reload.stock
    assert_equal 3, InventoryMovement.last.stock_before
    assert_equal 8, InventoryMovement.last.stock_after
    patch seller_inventory_path(@variant), params: { adjustment: { delta: -2, reason: "correction" } }
    assert_equal 6, @variant.reload.stock
    get seller_inventory_index_path
    assert_response :success
  end

  test "negative inventory and foreign variants are rejected" do
    sign_in @seller
    assert_no_difference "InventoryMovement.count" do
      patch seller_inventory_path(@variant), params: { adjustment: { delta: -20, reason: "correction" } }
    end
    assert_equal 3, @variant.reload.stock
    patch seller_inventory_path(@foreign_variant), params: { adjustment: { delta: 10, reason: "restock" } }
    assert_response :not_found
    assert_equal 2, @foreign_variant.reload.stock
  end

  test "anonymous, customer and suspended memberships cannot adjust inventory" do
    patch seller_inventory_path(@variant), params: { adjustment: { delta: 1, reason: "restock" } }
    assert_redirected_to new_user_session_path
    sign_in User.create!(email: "inventory-buyer@example.test", password: "password123")
    patch seller_inventory_path(@variant), params: { adjustment: { delta: 1, reason: "restock" } }
    assert_response :forbidden
    sign_in @seller
    @store.suspended!
    patch seller_inventory_path(@variant), params: { adjustment: { delta: 1, reason: "restock" } }
    assert_response :not_found
    assert_equal 3, @variant.reload.stock
  end
end
