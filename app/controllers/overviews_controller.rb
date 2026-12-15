class OverviewsController < ApplicationController
  # Capacity used for utilization: an 8-hour day, Monday to Friday.
  BOOKABLE_HOURS_PER_DAY = 8
  WORKING_DAYS_PER_WEEK = 5

  require_role :owner

  def show
    @today_jobs = Job.on_day(Date.current).not_cancelled.includes(:customer, :technician).chronological.to_a
    @today_counts = @today_jobs.map(&:status).tally

    @late = Job.late.includes(:customer, :technician).chronological
    @unassigned = Job.active.unassigned.where(starts_at: Time.current..).includes(:customer).chronological.limit(10)

    @technician_board = technician_board
    @week = week_stats(Date.current.all_week)
    @weekly_completed = weekly_completed(weeks: 8)
    @activity = StatusChange.includes(:user, job: :customer).recent.limit(15)
  end

  private
    def technician_board
      jobs_by_technician = @today_jobs.group_by(&:technician_id)

      User.technician.alphabetical.map do |technician|
        jobs = jobs_by_technician.fetch(technician.id, [])
        {
          technician: technician,
          current: jobs.find { |job| job.en_route? || job.in_progress? },
          next_up: jobs.find(&:scheduled?),
          done: jobs.count(&:completed?),
          total: jobs.size
        }
      end
    end

    def week_stats(range)
      jobs = Job.where(starts_at: range)
      booked = jobs.not_cancelled
      booked_minutes = booked.sum(:duration_minutes)
      capacity_minutes = User.technician.count * WORKING_DAYS_PER_WEEK * BOOKABLE_HOURS_PER_DAY * 60

      {
        booked: booked.count,
        completed: jobs.completed.count,
        cancelled: jobs.cancelled.count,
        booked_hours: (booked_minutes / 60.0).round(1),
        utilization: capacity_minutes.zero? ? 0 : (booked_minutes * 100.0 / capacity_minutes).round
      }
    end

    def weekly_completed(weeks:)
      first_week = Date.current.beginning_of_week - (weeks - 1).weeks
      counts = Job.completed
                  .where(starts_at: first_week.beginning_of_day..)
                  .pluck(:starts_at)
                  .map { |time| time.to_date.beginning_of_week }
                  .tally

      Array.new(weeks) { |i| first_week + i.weeks }.map { |week| [ week, counts.fetch(week, 0) ] }
    end
end
