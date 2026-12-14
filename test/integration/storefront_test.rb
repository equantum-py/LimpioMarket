require "test_helper"

class StorefrontTest < ActionDispatch::IntegrationTest
  include Devise::Test::IntegrationHelpers

  setup do
    MarketplaceContent.create!(key: "preopening_mode", title: "Modo preapertura", active: false)
    @shop = Store.create!(name: "Prueba local", status: :approved, address: "Ubicación de prueba")
    @category = Category.create!(name: "Almacén de prueba")
    @product = @shop.products.create!(category: @category, name: "Café prueba", active: true)
    @variant = @product.product_variants.create!(sku: "T1", stock: 3, price_pyg: 12500, brand: "Grano")
  end

  test "search, catalog and shop expose only published merchandise" do
    get catalog_path(q: "Café", brand: "Grano", min: 10000, max: 13000, stock: 1)
    assert_response :success
    assert_select ".goods strong", "Gs. 12.500"
    get shop_path(@shop)
    assert_select "p", /Ubicación de prueba/
    get product_path(@product)
    assert_select ".purchase"
    get sugerencias_path(q: "Café")
    assert_includes response.parsed_body, [@product.name, product_path(@product)]
    @shop.suspended!
    get product_path(@product)
    assert_response :not_found
    get sugerencias_path(q: "Café")
    assert_empty response.parsed_body
    get shop_path(@shop)
    assert_response :not_found
  end

  test "favorites, inventory and price revalidation at checkout" do
    sign_in User.create!(email: "front@example.test", password: "abc123456789")
    post favorite_path(@product)
    get favorites_path
    assert_select ".goods article", 1
    post cart_path, params: {variant: @variant.id, quantity: 2}
    get cart_path
    assert_select "h2", /25.000/
    assert_no_difference "Checkout.count" do
      post confirm_path, params: {prices: {@variant.id => 1}}
    end
    assert_difference "Checkout.count", 1 do
      post confirm_path, params: {prices: {@variant.id => 12500}}
    end
    assert_equal 1, @variant.reload.stock
    post cart_path, params: {variant: @variant.id, quantity: 2}
    get cart_path
    assert_select "p", /vacío/
  end

  test "CMS sections respect product selection and inventory" do
    HomeSection.create!(kind: "selected_products", selected_ids: [@product.id], published: true, title: "Selección")
    get root_path
    assert_select ".lm-dynamic-section .goods article", 1
    @category.update!(active: false)
    get root_path
    assert_select ".goods article", 0
  end
end
