require "test_helper"

class OverviewsControllerTest < ActionDispatch::IntegrationTest
  test "the owner sees today's overview" do
    sign_in_as users(:owner)
    get overview_path

    assert_response :success
    assert_select "h1", "How today is going"
  end

  test "the owner can add a technician" do
    sign_in_as users(:owner)

    assert_difference -> { User.technician.count } do
      post users_path, params: { user: { name: "New Tech", email_address: "new@example.com", role: "technician", password: "secret123" } }
    end
    assert_redirected_to users_path
  end

  test "a technician with open jobs can't be moved to another role" do
    sign_in_as users(:owner)

    patch user_path(users(:carlos)), params: { user: { role: "office" } }

    assert_response :unprocessable_entity
    assert users(:carlos).reload.technician?
  end
end
