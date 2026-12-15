require "application_system_test_case"

class OwnerOverviewTest < ApplicationSystemTestCase
  setup { sign_in_as users(:owner) }

  test "owner lands on overview and can open the schedule" do
    visit root_path
    assert_current_path overview_path
    assert_text "How today is going"

    click_link "Open today's schedule"
    assert_current_path schedule_path
    assert_text "Book job"
  end

  test "owner adds a technician from the team page" do
    visit users_path
    click_link "Add person"

    fill_in "Name", with: "Sam Tech"
    fill_in "Email", with: "sam@example.com"
    select "Technician", from: "Role"
    fill_in "Password", with: "secret123"
    click_button "Create User"

    assert_text "Sam Tech was added"
    assert_text "sam@example.com"
  end
end
