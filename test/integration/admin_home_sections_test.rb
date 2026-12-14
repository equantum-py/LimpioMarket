require "test_helper"
class AdminHomeSectionsTest < ActionDispatch::IntegrationTest
  include Devise::Test::IntegrationHelpers

  setup do
    @admin = User.create!(email: "sections-admin@example.test", password: "password123", role: :super_admin)
    @seller = User.create!(email: "sections-seller@example.test", password: "password123", role: :seller)
  end

  test "admin publishes editable section and drafts stay private" do
    sign_in @admin
    post admin_home_sections_path, params: {home_section: {kind: "text_image", title: "Hecho en Limpio", description: "Comprá a nuestros vecinos", item_limit: 4, published: true}}
    assert_response :see_other
    section = HomeSection.find_by!(title: "Hecho en Limpio")
    assert_equal @admin.id, section.updated_by_id
    get root_path
    assert_select ".lm-dynamic-section h2", "Hecho en Limpio"
    patch admin_home_section_path(section), params: {home_section: {published: false}}
    assert_response :see_other
    get root_path
    assert_select ".lm-dynamic-section h2", text: "Hecho en Limpio", count: 0
  end

  test "section ordering and invalid settings" do
    sign_in @admin
    first = HomeSection.create!(kind: "benefits", title: "Primero", position: 0)
    second = HomeSection.create!(kind: "benefits", title: "Segundo", position: 1)
    patch move_admin_home_section_path(second), params: {direction: "up"}
    assert_response :see_other
    assert_operator second.reload.position, :<, first.reload.position
    post admin_home_sections_path, params: {home_section: {kind: "not_allowed", title: "Incorrecto"}}
    assert_response :unprocessable_entity
  end

  test "seller cannot access homepage editor" do
    sign_in @seller
    get admin_home_sections_path
    assert_response :forbidden
    post admin_home_sections_path, params: {home_section: {kind: "benefits", title: "Prohibido", published: true}}
    assert_response :forbidden
  end
end
