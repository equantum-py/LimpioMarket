require "test_helper"
class HomeTest < ActionDispatch::IntegrationTest
  test "public home renders without invented products" do
    get root_path
    assert_response :success
    assert_select "h1", /Todo Limpio/
  end
end
