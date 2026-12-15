require "application_system_test_case"

class TechnicianWorkflowTest < ApplicationSystemTestCase
  test "technician works a job from my jobs through completion" do
    job = Job.create!(
      customer: customers(:alice),
      technician: users(:carlos),
      booked_by: users(:office),
      summary: "Running toilet",
      address: customers(:alice).address,
      starts_at: Time.zone.now.change(hour: 10, min: 0),
      duration_minutes: 60
    )

    sign_in_as users(:carlos)
    visit my_jobs_path

    assert_text "Running toilet"
    assert_text(/next up/i)

    click_button "On my way"
    assert_text(/en route/i)

    click_button "Start job"
    assert_text(/in progress/i)

    fill_in "Completion notes", with: "Replaced the flapper"
    click_button "Complete job"

    assert_text(/completed/i)
    assert job.reload.completed?
    assert_equal "Replaced the flapper", job.completion_notes
  end

  test "technician cannot open someone else's job in the browser" do
    sign_in_as users(:carlos)
    visit job_path(jobs(:jamie_afternoon))

    # authorize! sends them to root, which then sends technicians to My jobs.
    assert_current_path my_jobs_path
    assert_no_text jobs(:jamie_afternoon).summary
  end

  test "customer appointment page shows live status after technician leaves" do
    job = jobs(:carlos_morning)
    sign_in_as users(:carlos)
    visit job_path(job)
    click_button "On my way"
    assert_text(/en route/i)

    Capybara.using_session(:customer) do
      visit appointment_path(job.public_token)
      assert_text "Carlos is on the way"
      assert_no_text "gate code"
    end
  end
end
