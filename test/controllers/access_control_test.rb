require "test_helper"

class AccessControlTest < ActionDispatch::IntegrationTest
  test "signed-out visitors are sent to sign in" do
    get schedule_path
    assert_redirected_to new_session_path
  end

  test "each role lands on its own home page" do
    { owner: overview_path, office: schedule_path, carlos: my_jobs_path }.each do |user, path|
      sign_in_as users(user)
      get root_path
      assert_redirected_to path
      sign_out
    end
  end

  test "technicians can't see the office pages" do
    sign_in_as users(:carlos)

    [ schedule_path, jobs_path, new_job_path, customers_path, overview_path, users_path ].each do |path|
      get path
      assert_redirected_to root_path, "expected #{path} to be off limits"
    end
  end

  test "office staff can't see owner pages" do
    sign_in_as users(:office)

    [ overview_path, users_path ].each do |path|
      get path
      assert_redirected_to root_path
    end
  end

  test "a technician sees their own job but not someone else's" do
    sign_in_as users(:carlos)

    get job_path(jobs(:carlos_morning))
    assert_response :success

    get job_path(jobs(:jamie_afternoon))
    assert_redirected_to root_path
  end

  test "a technician can't change the status of someone else's job" do
    sign_in_as users(:carlos)

    patch job_status_path(jobs(:jamie_afternoon)), params: { status: "en_route" }

    assert_redirected_to root_path
    assert jobs(:jamie_afternoon).reload.scheduled?
  end

  test "a technician can't edit a job's booking" do
    sign_in_as users(:carlos)

    patch job_path(jobs(:carlos_morning)), params: { job: { starts_at: 2.days.from_now } }

    assert_redirected_to root_path
  end
end
