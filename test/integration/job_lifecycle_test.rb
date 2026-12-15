require "test_helper"

# One job end to end: the office books it, the technician works it, the
# customer and the owner see the result.
class JobLifecycleTest < ActionDispatch::IntegrationTest
  def sign_in(user)
    post session_path, params: { email_address: user.email_address, password: "password" }
    follow_redirect!
  end

  test "book, work and complete a job" do
    starts_at = Time.zone.now.change(hour: 14)

    sign_in users(:office)
    post jobs_path, params: { job: { customer_id: customers(:alice).id, technician_id: users(:carlos).id,
                                     summary: "Breaker keeps tripping", starts_at: starts_at.strftime("%Y-%m-%dT%H:%M"),
                                     duration_minutes: 90 } }
    job = Job.order(:id).last
    assert_redirected_to job_path(job)
    delete session_path

    sign_in users(:carlos)
    get my_jobs_path
    assert_select "##{ActionView::RecordIdentifier.dom_id(job, :my)}", text: /Breaker keeps tripping/

    patch job_status_path(job), params: { status: "en_route" }
    get appointment_path(job.public_token)
    assert_match "Carlos is on the way", response.body

    patch job_status_path(job), params: { status: "in_progress" }
    patch job_status_path(job), params: { status: "completed", note: "Split the kitchen circuit" }
    assert job.reload.completed?
    assert_equal "Split the kitchen circuit", job.completion_notes
    delete session_path

    sign_in users(:owner)
    get overview_path
    assert_match "Carlos Tech changed in progress → completed", response.body
  end
end
