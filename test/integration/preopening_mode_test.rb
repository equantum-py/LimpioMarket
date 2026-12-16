require "test_helper"

class PreopeningModeTest < ActionDispatch::IntegrationTest
  include Devise::Test::IntegrationHelpers

  test "public preopening is navigable and cannot purchase demonstration products" do
    assert PreopeningMode.enabled?
    get root_path
    assert_response :success
    assert_match(/Estamos preparando LimpioMarket/, response.body)
    assert_select ".lm-category-rail a[href]", count: 10
    assert_select ".lm-commercial-home .goods", 4
    assert_select ".goods a[href*='/productos/demo-']", minimum: 5
    assert_select "form[action='/carrito']", 0
    assert_match(/noindex/, response.headers.fetch("X-Robots-Tag"))

    get catalog_path(q: "Smartphone")
    assert_response :success
    assert_select ".goods article", 1
    get product_path("demo-2")
    assert_response :success
    assert_select "h1", text: /Smartphone/
    assert_select ".purchase", 0

    get shop_path("demo-1")
    assert_response :success
    assert_select ".goods article", 5
    get shops_path
    assert_response :success
    assert_select ".tiles .tile", 12

    get sugerencias_path(q: "Smartphone")
    assert_response :success
    assert_includes response.parsed_body, ["Smartphone 128 GB pantalla 6,6 pulgadas", product_path("demo-2")]

    post cart_path, params: {variant: "demo-2", quantity: 1}
    assert_response :forbidden
  end

  test "mode change is superadmin-only audited and immediately hides demonstration routes" do
    buyer = User.create!(email: "mode-buyer@example.test", password: "ExamplePassword123!")
    sign_in buyer
    patch admin_preopening_path, params: {enabled: "0"}
    assert_response :forbidden
    sign_out buyer

    admin = User.create!(email: "mode-admin@example.test", password: "ExamplePassword123!", role: :super_admin)
    sign_in admin
    assert_difference "MarketplaceModeChange.count", 1 do
      patch admin_preopening_path, params: {enabled: "0"}
      assert_response :see_other
    end
    assert_not PreopeningMode.enabled?
    assert_equal admin.id, MarketplaceModeChange.last.user_id

    get root_path
    assert_response :success
    assert_select "a[href*='/productos/demo-']", 0
    get catalog_path(q: "Smartphone")
    assert_response :success
    assert_select "a[href*='/productos/demo-']", 0
    get product_path("demo-2")
    assert_response :not_found
    get shop_path("demo-1")
    assert_response :not_found

    assert_difference "MarketplaceModeChange.count", 1 do
      patch admin_preopening_path, params: {enabled: "1"}
      assert_response :see_other
    end
    assert PreopeningMode.enabled?
    get root_path
    assert_select "a[href*='/productos/demo-']", minimum: 5
  end

  test "checkout endpoint refuses orders while demo mode is enabled" do
    buyer = User.create!(email: "demo-checkout@example.test", password: "ExamplePassword123!")
    sign_in buyer
    assert_no_difference "Checkout.count" do
      post checkouts_path, params: {items: [{variant_id: 1, quantity: 1}]}
      assert_response :forbidden
    end
  end
end
