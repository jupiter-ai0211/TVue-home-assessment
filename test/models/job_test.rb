require "test_helper"

class JobTest < ActiveSupport::TestCase
  setup do
    @carlos = users(:carlos)
    @existing = jobs(:carlos_morning) # 9:00–10:00 tomorrow
  end

  def build_job(starts_at:, duration: 60, technician: @carlos, **attributes)
    Job.new(customer: customers(:bob), booked_by: users(:office), summary: "Install ceiling fan",
            technician: technician, starts_at: starts_at, duration_minutes: duration, **attributes)
  end

  test "derives the end time from start and duration" do
    job = build_job(starts_at: @existing.ends_at + 1.hour, duration: 90)
    job.validate
    assert_equal job.starts_at + 90.minutes, job.ends_at
  end

  test "copies the customer's address when none is given" do
    job = build_job(starts_at: @existing.ends_at + 1.hour)
    job.save!
    assert_equal customers(:bob).address, job.address
  end

  test "rejects a booking that overlaps the technician's existing job" do
    job = build_job(starts_at: @existing.starts_at + 30.minutes)

    assert_not job.valid?
    assert_match "Carlos Tech is already booked", job.errors[:technician].first
  end

  test "rejects a booking that fully contains an existing job" do
    job = build_job(starts_at: @existing.starts_at - 1.hour, duration: 180)
    assert_not job.valid?
  end

  test "allows back-to-back bookings" do
    assert build_job(starts_at: @existing.ends_at).valid?
    assert build_job(starts_at: @existing.starts_at - 1.hour).valid?
  end

  test "allows the same time for a different technician" do
    assert build_job(starts_at: @existing.starts_at, technician: users(:jamie)).valid?
  end

  test "allows the same time when unassigned" do
    assert build_job(starts_at: @existing.starts_at, technician: nil).valid?
  end

  test "cancelled jobs free up the slot" do
    @existing.change_status(:cancelled, by: users(:office))
    assert build_job(starts_at: @existing.starts_at).valid?
  end

  test "reopening a cancelled job is blocked if its slot was taken" do
    @existing.change_status(:cancelled, by: users(:office))
    build_job(starts_at: @existing.starts_at).save!

    assert_not @existing.change_status(:scheduled, by: users(:office))
    assert @existing.reload.cancelled?
  end

  test "moving a job onto another booking is rejected" do
    job = build_job(starts_at: @existing.ends_at + 2.hours)
    job.save!

    assert_not job.update(starts_at: @existing.starts_at)
  end

  test "only technicians can be assigned" do
    job = build_job(starts_at: @existing.ends_at + 3.hours, technician: users(:office))
    assert_not job.valid?
    assert_includes job.errors[:technician], "must be a technician"
  end

  test "work can't start on an unassigned job" do
    job = build_job(starts_at: @existing.ends_at + 3.hours, technician: nil)
    job.save!

    assert_not job.change_status(:en_route, by: users(:office))
    assert job.reload.scheduled?
  end

  test "booking records who booked it" do
    job = build_job(starts_at: @existing.ends_at + 1.hour)
    job.save!

    change = job.status_changes.sole
    assert_nil change.from_status
    assert_equal "scheduled", change.to_status
    assert_equal users(:office), change.user
  end

  test "the assigned technician walks the job through the workflow" do
    assert_equal %w[en_route in_progress], @existing.allowed_statuses_for(@carlos)

    assert @existing.change_status(:en_route, by: @carlos)
    assert @existing.change_status(:in_progress, by: @carlos)
    assert @existing.change_status(:completed, by: @carlos, note: "Replaced the cartridge")

    assert @existing.reload.completed?
    assert_equal "Replaced the cartridge", @existing.completion_notes
    assert_equal %w[en_route in_progress completed], @existing.status_changes.map(&:to_status)
    assert_equal [ @carlos ], @existing.status_changes.map(&:user).uniq
  end

  test "technicians can't skip to completed or cancel" do
    assert_not @existing.change_status(:completed, by: @carlos)
    assert_not @existing.change_status(:cancelled, by: @carlos)
    assert @existing.reload.scheduled?
  end

  test "other technicians can't touch the job" do
    assert_empty @existing.allowed_statuses_for(users(:jamie))
    assert_not @existing.change_status(:en_route, by: users(:jamie))
  end

  test "office can cancel and reopen" do
    assert_includes @existing.allowed_statuses_for(users(:office)), "cancelled"
    assert @existing.change_status(:cancelled, by: users(:office), note: "Customer away")
    assert_equal %w[scheduled], @existing.allowed_statuses_for(users(:office))
    assert @existing.change_status(:scheduled, by: users(:office))
  end

  test "a technician can update a job even if it overlaps something booked before the rule existed" do
    clash = build_job(starts_at: @existing.starts_at)
    clash.validate
    clash.save!(validate: false)

    assert @existing.change_status(:en_route, by: @carlos)
  end

  test "late means scheduled and past its start time" do
    job = build_job(starts_at: 30.minutes.ago, technician: users(:jamie))
    assert job.late?

    job.status = "en_route"
    assert_not job.late?
  end
end
