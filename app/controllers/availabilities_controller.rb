# Renders who is free around a proposed booking, so the office can pick a
# technician before saving instead of finding out from a validation error.
class AvailabilitiesController < ApplicationController
  require_role :staff

  def show
    @starts_at = parse_time(params[:starts_at])
    @duration = params[:duration_minutes].to_i.clamp(15, 12 * 60)
    @ends_at = @starts_at + @duration.minutes if @starts_at
    @date = (@starts_at || Time.current).to_date
    @selected_technician_id = params[:technician_id].presence&.to_i

    @technicians = User.technician.alphabetical
    @jobs_by_technician = Job.not_cancelled
                             .on_day(@date)
                             .where.not(technician_id: nil)
                             .where.not(id: params[:job_id].presence)
                             .includes(:customer)
                             .chronological
                             .group_by(&:technician_id)
  end

  private
    def parse_time(value)
      Time.zone.parse(value) if value.present?
    rescue ArgumentError
      nil
    end
end
