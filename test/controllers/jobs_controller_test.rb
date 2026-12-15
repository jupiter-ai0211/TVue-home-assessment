require "test_helper"

class JobsControllerTest < ActionDispatch::IntegrationTest
  setup { sign_in_as users(:office) }

  def job_params(starts_at:, technician: users(:carlos))
    { customer_id: customers(:bob).id, technician_id: technician&.id, summary: "Running toilet",
      address: "", starts_at: starts_at.strftime("%Y-%m-%dT%H:%M"), duration_minutes: 60 }
  end

  test "office books a job for a customer and assigns a technician" do
    starts_at = jobs(:carlos_morning).ends_at

    assert_difference -> { Job.count } do
      post jobs_path, params: { job: job_params(starts_at: starts_at) }
    end

    job = Job.last
    assert_redirected_to job_path(job)
    assert_equal users(:carlos), job.technician
    assert_equal users(:office), job.booked_by
    assert_equal starts_at, job.starts_at
    assert_equal customers(:bob).address, job.address
  end

  test "double-booking a technician is refused with an explanation" do
    assert_no_difference -> { Job.count } do
      post jobs_path, params: { job: job_params(starts_at: jobs(:carlos_morning).starts_at + 15.minutes) }
    end

    assert_response :unprocessable_entity
    assert_match "Carlos Tech is already booked", response.body
  end

  test "the new job form can be pre-filled from the schedule" do
    get new_job_path(technician_id: users(:jamie).id, starts_at: "2027-01-05T14:00:00-05:00")
    assert_response :success
    assert_select "select#job_technician_id option[selected][value=?]", users(:jamie).id.to_s
  end

  test "office can cancel a job with a note" do
    patch job_status_path(jobs(:carlos_morning)), params: { status: "cancelled", note: "Customer called to cancel" }

    job = jobs(:carlos_morning).reload
    assert job.cancelled?
    assert_equal "Customer called to cancel", job.status_changes.last.note
  end

  test "availability marks who is busy at the proposed time" do
    get availability_path(starts_at: jobs(:carlos_morning).starts_at.iso8601, duration_minutes: 60)

    assert_response :success
    assert_select "##{ActionView::RecordIdentifier.dom_id(users(:carlos), :availability)}", text: /Busy then/
  end

  test "schedule shows the day's jobs per technician" do
    get schedule_path(date: jobs(:carlos_morning).starts_at.to_date.iso8601)

    assert_response :success
    assert_select "##{ActionView::RecordIdentifier.dom_id(jobs(:carlos_morning), :slot)}"
  end
end
