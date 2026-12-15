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

  test "lists upcoming jobs" do
    get jobs_path(filter: "upcoming")
    assert_response :success
    assert_match jobs(:carlos_morning).summary, response.body
  end

  test "lists unassigned jobs" do
    starts_at = jobs(:carlos_morning).ends_at + 3.hours
    Job.create!(customer: customers(:bob), booked_by: users(:office), summary: "Needs tech",
                starts_at: starts_at, duration_minutes: 60, address: customers(:bob).address)

    get jobs_path(filter: "unassigned")
    assert_response :success
    assert_match "Needs tech", response.body
  end

  test "shows a job to office staff" do
    get job_path(jobs(:carlos_morning))
    assert_response :success
    assert_match jobs(:carlos_morning).summary, response.body
  end

  test "updates a job booking" do
    job = jobs(:jamie_afternoon)
    new_start = job.ends_at + 1.hour

    patch job_path(job), params: {
      job: { summary: "AC tune-up", starts_at: new_start.strftime("%Y-%m-%dT%H:%M"),
             duration_minutes: 90, customer_id: job.customer_id, technician_id: job.technician_id,
             address: job.address }
    }

    job.reload
    assert_redirected_to job_path(job)
    assert_equal "AC tune-up", job.summary
    assert_equal 90, job.duration_minutes
  end

  test "refuses an update that would double-book" do
    job = jobs(:jamie_afternoon)

    patch job_path(job), params: {
      job: { summary: job.summary, starts_at: jobs(:carlos_morning).starts_at.strftime("%Y-%m-%dT%H:%M"),
             duration_minutes: 60, customer_id: job.customer_id, technician_id: users(:carlos).id,
             address: job.address }
    }

    assert_response :unprocessable_entity
    assert_equal users(:jamie), job.reload.technician
  end

  test "soft-deletes a job and keeps the row" do
    job = jobs(:jamie_afternoon)

    assert_difference -> { Job.count }, -1 do
      assert_no_difference -> { Job.with_discarded.count } do
        delete job_path(job)
      end
    end

    assert_redirected_to schedule_path(date: job.starts_at.to_date)
    assert Job.with_discarded.find(job.id).discarded?
    assert_nil Job.find_by(id: job.id)
  end

  test "edge resize can patch starts_at and duration as json" do
    job = jobs(:jamie_afternoon)
    new_start = job.starts_at + 30.minutes

    patch job_path(job),
          params: { job: { starts_at: new_start.iso8601, duration_minutes: 90 } },
          as: :json

    assert_response :success
    json = JSON.parse(response.body)
    job.reload
    assert_equal 90, job.duration_minutes
    assert_equal new_start, job.starts_at
    assert_equal 90, json["duration_minutes"]
    assert_equal job.starts_at.iso8601, json["starts_at"]
  end

  test "edge resize json update reports overlap errors" do
    job = jobs(:jamie_afternoon)

    patch job_path(job),
          params: { job: { starts_at: jobs(:carlos_morning).starts_at.iso8601, duration_minutes: 60,
                           technician_id: users(:carlos).id } },
          as: :json

    assert_response :unprocessable_entity
    assert_match(/already booked/i, JSON.parse(response.body)["errors"].join)
  end
end

