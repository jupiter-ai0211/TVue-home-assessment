require "application_system_test_case"

class AuthenticationTest < ApplicationSystemTestCase
  test "office signs in and lands on the schedule" do
    visit new_session_path
    fill_in "Email", with: users(:office).email_address
    fill_in "Password", with: "password"
    click_button "Sign in"

    assert_current_path schedule_path, wait: 5
    assert_text "Book job"
  end

  test "bad credentials stay on the sign-in page" do
    visit new_session_path
    fill_in "Email", with: users(:office).email_address
    fill_in "Password", with: "wrong-password"
    click_button "Sign in"

    assert_current_path new_session_path, wait: 5
    assert_text "Try another email address or password"
  end

  test "signed-out visitor is sent to sign in" do
    visit schedule_path
    assert_current_path new_session_path
  end
end
