require "test_helper"
class SellerOrdersTest < ActionDispatch::IntegrationTest
  include Devise::Test::IntegrationHelpers

  setup do
    @seller = User.create!(email: "order-seller@example.test", password: "password123", role: :seller)
    @buyer = User.create!(email: "order-buyer@example.test", password: "password123", role: :customer)
    @other_seller = User.create!(email: "order-other@example.test", password: "password123", role: :seller)
    @store = Store.create!(name: "Pedidos tienda", status: :approved, commission_bps: 500)
    @other = Store.create!(name: "Pedidos otra", status: :approved)
    StoreMembership.create!(user: @seller, store: @store)
    StoreMembership.create!(user: @other_seller, store: @other)
    category = Category.create!(name: "Pedidos categoria")
    @variant = @store.products.create!(name: "Producto pedido", active: true, category: category).product_variants.create!(sku: "PED-1", price_pyg: 10000, stock: 10)
    @other_variant = @other.products.create!(name: "Producto ajeno", active: true, category: category).product_variants.create!(sku: "OTH-1", price_pyg: 25000, stock: 8)
    @checkout = CheckoutCreator.call(user: @buyer, items: [{variant_id: @variant.id, quantity: 2}, {variant_id: @other_variant.id, quantity: 1}])
    @order = @checkout.orders.find_by!(store: @store)
    @foreign_order = @checkout.orders.find_by!(store: @other)
  end

  test "only assigned store orders are visible and searchable" do
    sign_in @seller
    get seller_orders_path
    assert_response :success
    assert_select "h2 a", text: "Pedido ##{@order.id}"
    assert_select "h2 a", text: "Pedido ##{@foreign_order.id}", count: 0
    get seller_orders_path(q: "PED-1")
    assert_response :success
    assert_select "h2 a", text: "Pedido ##{@order.id}"
    get seller_order_path(@foreign_order)
    assert_response :not_found
    patch seller_order_path(@foreign_order), params: {order: {status: "confirmed"}}
    assert_response :not_found
    assert_equal "pending", @foreign_order.reload.status
  end

  test "pickup lifecycle and immutable pricing" do
    sign_in @seller
    patch seller_order_path(@order), params: {order: {status: "confirmed", subtotal_pyg: 1, commission_pyg: 0}}
    assert_response :see_other
    assert_equal "confirmed", @order.reload.status
    assert_equal 20000, @order.subtotal_pyg
    assert_equal 1000, @order.commission_pyg
    patch seller_order_path(@order), params: {order: {status: "preparing"}}
    patch seller_order_path(@order), params: {order: {status: "ready_for_pickup"}}
    patch seller_order_path(@order), params: {order: {status: "delivered"}}
    assert_equal "delivered", @order.reload.status
    assert_equal 4, @order.order_events.count
    patch seller_order_path(@order), params: {order: {status: "cancelled"}}
    assert_equal "delivered", @order.reload.status
  end

  test "cancel once restores stock exactly once" do
    sign_in @seller
    assert_equal 8, @variant.reload.stock
    assert_difference "InventoryMovement.count", 1 do
      patch seller_order_path(@order), params: {order: {status: "cancelled"}}
    end
    assert_equal "cancelled", @order.reload.status
    assert_equal 10, @variant.reload.stock
    assert_equal 1, InventoryMovement.where(order: @order, reason: "order_cancel").count
    assert_no_difference "InventoryMovement.count" do
      patch seller_order_path(@order), params: {order: {status: "cancelled"}}
    end
    assert_equal 10, @variant.reload.stock
    assert_equal 1, @order.order_events.count
  end

  test "invalid transitions, unauthorized buyers and restricted stores" do
    sign_in @seller
    patch seller_order_path(@order), params: {order: {status: "delivered"}}
    assert_equal "pending", @order.reload.status
    sign_out @seller
    sign_in @buyer
    get seller_orders_path
    assert_response :forbidden
    sign_out @buyer
    sign_in @seller
    @store.suspended!
    get seller_order_path(@order)
    assert_response :not_found
  end

  test "super administrator can see all orders" do
    admin = User.create!(email: "order-admin@example.test", password: "password123", role: :super_admin)
    sign_in admin
    get seller_orders_path
    assert_response :success
    assert_select "h2 a", text: "Pedido ##{@order.id}"
    assert_select "h2 a", text: "Pedido ##{@foreign_order.id}"
    get seller_order_path(@foreign_order)
    assert_response :success
  end

  test "delivery states and commercial totals" do
    @order.update!(fulfillment: "delivery")
    assert_equal 20000, @order.total_pyg
    assert_equal 19000, @order.net_pyg
    sign_in @seller
    patch seller_order_path(@order), params: {order: {status: "confirmed"}}
    patch seller_order_path(@order), params: {order: {status: "preparing"}}
    patch seller_order_path(@order), params: {order: {status: "ready_for_pickup"}}
    assert_equal "preparing", @order.reload.status
    patch seller_order_path(@order), params: {order: {status: "in_transit"}}
    assert_equal "in_transit", @order.reload.status
  end
end
