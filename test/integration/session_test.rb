require "test_helper"

class SessionTest < ActionDispatch::IntegrationTest
  test "Devise session persists through navigation and ends on logout" do
    user = User.create!(email: "session@example.test", password: "test-only-password")
    get new_user_session_path
    assert_response :success
    assert_select "script[type=importmap]", /@hotwired/
    post user_session_path, params: {user: {email: user.email, password: "test-only-password"}}
    assert_response :redirect
    get root_path
    assert_select "button", "Salir"
    delete destroy_user_session_path
    assert_response :redirect
    get root_path
    assert_select "a[href=?]", new_user_session_path, text: "Ingresar"
  end
end
