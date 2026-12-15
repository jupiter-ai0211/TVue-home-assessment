class SchedulesController < ApplicationController
  WORKDAY_HOURS = (7..19)

  require_role :staff

  def show
    @date = requested_date || Date.current
    @technicians = User.technician.alphabetical

    jobs = Job.on_day(@date).includes(:customer, :technician).chronological.to_a
    @cancelled, booked = jobs.partition(&:cancelled?)
    @unassigned, assigned = booked.partition { |job| job.technician_id.nil? }
    @jobs_by_technician = assigned.group_by(&:technician_id)
    @counts = booked.map(&:status).tally

    @hours = visible_hours(booked)
    @day_start = @date.in_time_zone.change(hour: @hours.first)
  end

  private
    def requested_date
      Date.iso8601(params[:date]) if params[:date].present?
    rescue Date::Error
      nil
    end

    # Normal working hours, stretched if anything is booked outside them.
    def visible_hours(jobs)
      first = [ WORKDAY_HOURS.first, *jobs.map { |job| job.starts_at.hour } ].min
      last = [ WORKDAY_HOURS.last, *jobs.map { |job| job.ends_at.to_date > @date ? 24 : (job.ends_at - 1.second).hour + 1 } ].max
      (first..[ last, 24 ].min)
    end
end
