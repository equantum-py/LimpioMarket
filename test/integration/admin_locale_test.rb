require "test_helper"
class AdminLocaleTest < ActionDispatch::IntegrationTest
  include Devise::Test::IntegrationHelpers

  test "already logged in users see a Spanish notification rather than an authentication error" do
    user = User.create!(email: "spanish-test@example.test", password: "password123")
    sign_in user
    get new_user_session_path
    assert_redirected_to root_path
    follow_redirect!
    assert_response :success
    assert_equal "Ya iniciaste sesión.", flash[:alert]
    assert_select ".workspace-flash.is-success", text: /Ya iniciaste sesión/
    assert_select ".workspace-flash.is-danger", count: 0
    assert_equal :"es-PY", I18n.locale
  end

  test "Spanish validation errors remain available" do
    assert_equal "no puede quedar vacío", I18n.t("errors.messages.blank", locale: :"es-PY")
    assert_equal "Ya iniciaste sesión.", I18n.t("devise.failure.already_authenticated", locale: :"es-PY")
  end
end
