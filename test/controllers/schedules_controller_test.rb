require "test_helper"

class SchedulesControllerTest < ActionDispatch::IntegrationTest
  setup { sign_in_as users(:office) }

  test "shows schedule for a chosen date" do
    date = jobs(:carlos_morning).starts_at.to_date
    get schedule_path(date: date.iso8601)

    assert_response :success
    assert_match users(:carlos).name, response.body
    assert_select "##{ActionView::RecordIdentifier.dom_id(jobs(:carlos_morning), :slot)}"
  end

  test "defaults to today when no date given" do
    get schedule_path
    assert_response :success
    assert_select "h1"
  end

  test "owner can open the schedule" do
    sign_out
    sign_in_as users(:owner)
    get schedule_path
    assert_response :success
  end
end
