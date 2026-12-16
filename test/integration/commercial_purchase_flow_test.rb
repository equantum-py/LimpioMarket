require "test_helper"

class CommercialPurchaseFlowTest < ActionDispatch::IntegrationTest
  include Devise::Test::IntegrationHelpers

  test "buyer finds and buys two stores' products and each seller receives only their order" do
    MarketplaceContent.create!(key: "preopening_mode", title: "Modo preapertura", active: false)
    buyer = User.create!(email: "flow-buyer@example.test", password: "password123")
    seller_a = User.create!(email: "flow-seller-a@example.test", password: "password123", role: :seller)
    seller_b = User.create!(email: "flow-seller-b@example.test", password: "password123", role: :seller)
    shop_a = Store.create!(name: "Comercio prueba A", status: :approved)
    shop_b = Store.create!(name: "Comercio prueba B", status: :approved)
    StoreMembership.create!(user: seller_a, store: shop_a)
    StoreMembership.create!(user: seller_b, store: shop_b)
    category = Category.create!(name: "Tecnología prueba")
    product_a = shop_a.products.create!(name: "Auricular prueba", category: category, active: true)
    product_b = shop_b.products.create!(name: "Cable prueba", category: category, active: true)
    variant_a = product_a.product_variants.create!(sku: "FLOW-A", stock: 4, price_pyg: 10000, options: {color: "Negro"})
    out_of_stock = product_a.product_variants.create!(sku: "FLOW-A2", stock: 0, price_pyg: 9000, options: {color: "Blanco"})
    variant_b = product_b.product_variants.create!(sku: "FLOW-B", stock: 2, price_pyg: 15000)

    get root_path
    assert_response :success
    assert_select ".dock a[href='#{new_user_session_path}']", text: /Mi cuenta/
    get sugerencias_path(q: "Auricular")
    assert_includes response.parsed_body, [product_a.name, product_path(product_a)]
    get catalog_path(q: "Auricular", stock: 1)
    assert_response :success
    assert_select ".goods article h3", text: product_a.name
    get catalog_path(category: category.id)
    assert_response :success
    assert_select ".goods article", 2
    get product_path(product_a, variant: out_of_stock.id)
    assert_response :success
    assert_select "p", text: "Agotado"
    assert_select ".purchase", 0
    get product_path(product_a, variant: variant_a.id)
    assert_response :success
    assert_select ".purchase input[name=variant][value='#{variant_a.id}']"
    assert_select "p", text: /4 disponibles/
    sign_in buyer
    post cart_path, params: {variant: variant_a.id, quantity: 2}
    assert_redirected_to cart_path
    post cart_path, params: {variant: variant_b.id, quantity: 1}
    assert_redirected_to cart_path
    get cart_path
    assert_response :success
    assert_select "h2", text: product_a.name
    assert_select "h2", text: product_b.name
    assert_select "h2", text: /35.000/
    assert_select "form[action='#{confirm_path}']", count: 1
    assert_no_difference ["Checkout.count", "Order.count"] do
      post confirm_path, params: {prices: {variant_a.id => 1, variant_b.id => 15000}}
    end
    assert_equal 4, variant_a.reload.stock
    assert_equal 2, variant_b.reload.stock
    assert_difference "Checkout.count", 1 do
      assert_difference "Order.count", 2 do
        post confirm_path, params: {prices: {variant_a.id => 10000, variant_b.id => 15000}}
      end
    end
    assert_redirected_to cart_path
    follow_redirect!
    assert_match(/Pedido registrado/, response.body)
    assert_match(/carrito está vacío/, response.body)
    assert_equal 2, variant_a.reload.stock
    assert_equal 1, variant_b.reload.stock
    checkout = buyer.checkouts.last
    order_a = checkout.orders.find_by!(store: shop_a)
    order_b = checkout.orders.find_by!(store: shop_b)
    assert_equal 20000, order_a.subtotal_pyg
    assert_equal 15000, order_b.subtotal_pyg
    assert_equal 2, order_a.order_items.sole.quantity
    assert_equal 1, order_b.order_items.sole.quantity
    sign_out buyer
    [[seller_a, order_a, order_b], [seller_b, order_b, order_a]].each do |seller, own, foreign|
      sign_in seller
      get seller_orders_path
      assert_response :success
      assert_select "h2 a", text: "Pedido ##{own.id}"
      assert_select "h2 a", text: "Pedido ##{foreign.id}", count: 0
      get seller_order_path(own)
      assert_response :success
      get seller_order_path(foreign)
      assert_response :not_found
      sign_out seller
    end
  end
end
