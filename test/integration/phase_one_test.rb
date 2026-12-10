require "test_helper"
class PhaseOneTest < ActionDispatch::IntegrationTest
  include Devise::Test::IntegrationHelpers
  setup do
    @buyer = User.create!(email: "buyer@example.test", password: "password123")
    @seller = User.create!(email: "seller@example.test", password: "password123", role: :seller)
    @a = Store.create!(name: "A", status: :approved, commission_bps: 500)
    @b = Store.create!(name: "B", status: :approved)
    StoreMembership.create!(user: @seller, store: @a)
    category = Category.create!(name: "General")
    @p = @a.products.create!(name: "A", category: category, active: true)
    @q = @b.products.create!(name: "B", category: category, active: true)
    @v = @p.product_variants.create!(sku: "A", price_pyg: 10000, stock: 2)
    @w = @q.product_variants.create!(sku: "B", price_pyg: 20000, stock: 2)
  end
  test "foreign store cannot modify product or order" do
    order = CheckoutCreator.call(user: @buyer, items: [{variant_id: @w.id, quantity: 1}]).orders.first
    refute ProductPolicy.new(@seller, @q).update?
    refute OrderPolicy.new(@seller, order).update?
    refute OrderPolicy::Scope.new(@seller, Order).resolve.exists?(order.id)
    sign_in @seller
    patch seller_product_path(@q), params: {product: {name: "changed"}}
    assert_response :not_found
  end
  test "registration ignores administrative parameters" do
    post user_registration_path, params: {user: {email: "new@example.test", password: "password123", password_confirmation: "password123", role: "super_admin", admin: true}}
    assert User.find_by!(email: "new@example.test").customer?
  end
  test "suspended store cannot publish" do
    @a.suspended!
    refute ProductPolicy.new(@seller, @p).create?
    refute ProductPolicy.new(@seller, @p).update?
  end
  test "server prices and commission and multistore split" do
    checkout = CheckoutCreator.call(user: @buyer, items: [{variant_id: @v.id, quantity: 1, price_pyg: 1}, {variant_id: @w.id, quantity: 1}])
    assert_equal 2, checkout.orders.count
    order = checkout.orders.find_by!(store: @a)
    assert_equal 10000, order.subtotal_pyg
    assert_equal 500, order.commission_pyg
    assert_equal 10000, order.order_items.first.unit_price_pyg
  end
  test "database rejects cross store item" do
    order = CheckoutCreator.call(user: @buyer, items: [{variant_id: @v.id, quantity: 1}]).orders.first
    assert_raises ActiveRecord::InvalidForeignKey do
      OrderItem.transaction(requires_new: true) do
        OrderItem.insert_all!([{order_id: order.id, product_variant_id: @w.id, store_id: @a.id, quantity: 1, unit_price_pyg: 1, product_name: "B"}])
      end
    end
  end
end
