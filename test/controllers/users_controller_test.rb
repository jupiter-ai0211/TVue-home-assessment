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

  test "soft-deletes a team member without open jobs" do
    tech = User.create!(name: "Temp Tech", email_address: "temp.tech@example.com", role: "technician", password: "secret123")

    assert_difference -> { User.count }, -1 do
      assert_no_difference -> { User.with_discarded.count } do
        delete user_path(tech)
      end
    end

    assert_redirected_to users_path
    assert User.with_discarded.find(tech.id).discarded?
  end

  test "refuses to delete a technician with open jobs" do
    tech = users(:carlos)

    assert_no_difference -> { User.count } do
      delete user_path(tech)
    end

    assert_redirected_to edit_user_path(tech)
    assert_match(/open jobs/i, flash[:alert].to_s)
  end

  test "refuses to delete own account" do
    assert_no_difference -> { User.count } do
      delete user_path(users(:owner))
    end
    assert_redirected_to edit_user_path(users(:owner))
  end
end

