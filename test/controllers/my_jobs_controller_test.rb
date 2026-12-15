require "test_helper"

class MyJobsControllerTest < ActionDispatch::IntegrationTest
  test "technician sees their upcoming jobs" do
    sign_in_as users(:carlos)
    get my_jobs_path

    assert_response :success
    assert_match jobs(:carlos_morning).summary, response.body
    assert_no_match jobs(:jamie_afternoon).summary, response.body
  end

  test "technician can mark their job en route" do
    sign_in_as users(:carlos)

    patch job_status_path(jobs(:carlos_morning)), params: { status: "en_route" }

    assert jobs(:carlos_morning).reload.en_route?
    assert_response :redirect
  end

  test "office cannot open my jobs" do
    sign_in_as users(:office)
    get my_jobs_path
    assert_redirected_to root_path
  end
end
