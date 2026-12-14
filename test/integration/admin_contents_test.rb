require "test_helper"
class AdminContentsTest < ActionDispatch::IntegrationTest
  include Devise::Test::IntegrationHelpers
  setup do
    @admin = User.create!(email: "cms-admin@example.test", password: "password123", role: :super_admin)
    @seller = User.create!(email: "cms-seller@example.test", password: "password123", role: :seller)
  end
  test "only superadmin manages CMS and published hero appears on home" do
    sign_in @seller
    get admin_contents_path
    assert_response :forbidden
    post admin_contents_path, params: {marketplace_content: {key: "home_hero", title: "No autorizado", active: true}}
    assert_response :forbidden
    sign_out @seller
    sign_in @admin
    get admin_contents_path
    assert_response :success
    post admin_contents_path, params: {marketplace_content: {key: "home_hero", title: "Feria de Limpio",
      body: "Comprá en comercios de nuestra ciudad.", button_label: "Ver catálogo",
      button_url: "/#productos", active: true, position: 0}}
    assert_response :see_other
    content = MarketplaceContent.find_by!(key: "home_hero")
    assert_equal @admin.id, content.updated_by_id
    get root_path
    assert_response :success
    assert_select ".hero h1", "Feria de Limpio"
    assert_select '.hero a[href="/#productos"]', text: /Ver catálogo/
    patch admin_content_path(content), params: {marketplace_content: {active: false}}
    assert_response :see_other
    get root_path
    assert_select ".hero h1", text: /Todo Limpio/
  end
  test "rejects unsafe URLs and duplicate content keys" do
    sign_in @admin
    post admin_contents_path, params: {marketplace_content: {key: "home_hero", title: "Peligro",
      active: true, button_url: "https://externo.test"}}
    assert_response :unprocessable_entity
    assert_not MarketplaceContent.exists?(key: "home_hero")
    post admin_contents_path, params: {marketplace_content: {key: "home_hero", title: "Correcto", active: true}}
    assert_response :see_other
    post admin_contents_path, params: {marketplace_content: {key: "home_hero", title: "Duplicado", active: true}}
    assert_response :unprocessable_entity
    assert_equal 1, MarketplaceContent.where(key: "home_hero").count
    get new_admin_content_path(key: "no_permitido")
    assert_response :not_found
  end
  test "unauthenticated users cannot access CMS" do
    get admin_contents_path
    assert_redirected_to new_user_session_path
    get root_path
    assert_response :success
  end
end
