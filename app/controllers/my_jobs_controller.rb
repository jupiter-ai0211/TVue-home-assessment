class MyJobsController < ApplicationController
  require_role :technician

  def index
    jobs = current_user.assigned_jobs.not_cancelled.includes(:customer)

    @overdue = jobs.active.where(starts_at: ...Date.current.beginning_of_day).chronological
    @today = jobs.on_day(Date.current).chronological.to_a
    @current = @today.find { |job| job.en_route? || job.in_progress? }
    @next_up = @today.find(&:scheduled?) unless @current
    @upcoming = jobs.where(starts_at: Date.current.tomorrow.beginning_of_day..Date.current.advance(days: 7).end_of_day)
                    .chronological
                    .group_by { |job| job.starts_at.to_date }
  end
end
