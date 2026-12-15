require "application_system_test_case"

class OfficeBookingTest < ApplicationSystemTestCase
  setup { sign_in_as users(:office) }

  test "office books a job from the schedule" do
    starts_at = jobs(:carlos_morning).ends_at + 30.minutes

    visit new_job_path(technician_id: users(:jamie).id, starts_at: starts_at.iso8601)

    select "#{customers(:alice).name} · #{customers(:alice).phone}", from: "Customer"
    fill_in "What needs doing", with: "Outdoor outlet not working"
    fill_in "Service address", with: customers(:alice).address
    select "1h", from: "Expected length"
    select users(:jamie).name, from: "Technician"
    click_button "Book job"

    assert_text "Job booked for #{customers(:alice).name}"
    assert_text "Outdoor outlet not working"
    assert_text users(:jamie).name
  end

  test "office is blocked from double-booking a technician" do
    visit new_job_path(technician_id: users(:carlos).id, starts_at: jobs(:carlos_morning).starts_at.iso8601)

    select "#{customers(:bob).name} · #{customers(:bob).phone}", from: "Customer"
    fill_in "What needs doing", with: "Should not save"
    fill_in "Service address", with: customers(:bob).address
    select users(:carlos).name, from: "Technician"
    click_button "Book job"

    assert_text "Carlos Tech is already booked"
  end

  test "office adds a customer and opens booking" do
    visit new_customer_path
    fill_in "Name", with: "Elena Customer"
    fill_in "Phone", with: "(555) 200-5555"
    fill_in "Service address", with: "77 River Rd, Springfield"
    click_button "Create Customer"

    assert_text "Elena Customer was added"
    click_link "Book job"

    assert_text "Book a job"
    assert_selector "select#job_customer_id option[selected]", text: /Elena Customer/
  end
end
