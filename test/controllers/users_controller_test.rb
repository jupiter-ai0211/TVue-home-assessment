require "test_helper"

class UsersControllerTest < ActionDispatch::IntegrationTest
  setup { sign_in_as users(:owner) }

  test "lists the team by role" do
    get users_path
    assert_response :success
    assert_match users(:carlos).name, response.body
    assert_match users(:office).name, response.body
  end

  test "creates a technician" do
    assert_difference -> { User.technician.count } do
      post users_path, params: {
        user: { name: "Pat Tech", email_address: "pat@example.com", role: "technician", password: "secret123", phone: "(555) 010-3000" }
      }
    end
    assert_redirected_to users_path
  end

  test "rejects invalid team member" do
    assert_no_difference -> { User.count } do
      post users_path, params: { user: { name: "", email_address: "bad", role: "technician", password: "x" } }
    end
    assert_response :unprocessable_entity
  end

  test "updates a team member without changing password when blank" do
    digest = users(:jamie).password_digest
    patch user_path(users(:jamie)), params: { user: { name: "Jamie Updated", password: "" } }

    jamie = users(:jamie).reload
    assert_redirected_to users_path
    assert_equal "Jamie Updated", jamie.name
    assert_equal digest, jamie.password_digest
  end

  test "owner cannot change their own role" do
    patch user_path(users(:owner)), params: { user: { role: "office" } }

    assert_response :unprocessable_entity
    assert users(:owner).reload.owner?
  end
end
