require "test_helper"

class AppointmentsControllerTest < ActionDispatch::IntegrationTest
  test "a customer can open their appointment without signing in" do
    job = jobs(:jamie_afternoon)
    get appointment_path(job.public_token)

    assert_response :success
    assert_match "Jamie is booked for your visit", response.body
  end

  test "internal notes and other customers are not shown" do
    get appointment_path(jobs(:jamie_afternoon).public_token)

    assert_no_match "gate code", response.body
    assert_no_match customers(:alice).name, response.body
  end

  test "an unknown token is a 404" do
    get appointment_path("not-a-real-token")
    assert_response :not_found
  end
end
