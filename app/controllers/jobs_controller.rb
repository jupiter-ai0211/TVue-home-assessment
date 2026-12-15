class JobsController < ApplicationController
  FILTERS = %w[upcoming unassigned late past cancelled].freeze

  require_role :staff, except: :show
  before_action :set_job, only: %i[show edit update]

  def index
    @filter = params[:filter].presence_in(FILTERS) || "upcoming"
    @jobs = filtered_jobs(@filter).includes(:customer, :technician).limit(200)
  end

  def show
    authorize! @job.visible_to?(current_user)
    @status_changes = @job.status_changes.includes(:user)
  end

  def new
    @job = Job.new(new_job_defaults)
    @job.address ||= @job.customer&.address
  end

  def create
    @job = Job.new(job_params.merge(booked_by: current_user))
    if @job.save
      redirect_to @job, notice: "Job booked for #{@job.customer.name}."
    else
      render :new, status: :unprocessable_entity
    end
  end

  def edit
  end

  def update
    if @job.update(job_params)
      redirect_to @job, notice: "Job updated."
    else
      render :edit, status: :unprocessable_entity
    end
  end

  private
    def set_job
      @job = Job.find(params[:id])
    end

    def job_params
      params.expect(job: %i[customer_id technician_id summary details address starts_at duration_minutes])
    end

    def filtered_jobs(filter)
      today = Time.current.beginning_of_day
      case filter
      when "upcoming" then Job.not_cancelled.where(starts_at: today..).chronological
      when "unassigned" then Job.active.unassigned.chronological
      when "late" then Job.late.chronological
      when "past" then Job.where(starts_at: ...today).order(starts_at: :desc)
      when "cancelled" then Job.cancelled.order(starts_at: :desc)
      end
    end

    # Lets the schedule and customer pages open the form pre-filled.
    def new_job_defaults
      {
        customer_id: params[:customer_id],
        technician_id: params[:technician_id],
        starts_at: requested_start || (requested_date || Date.current + 1).in_time_zone.change(hour: 9),
        duration_minutes: 60
      }
    end

    def requested_start
      Time.zone.parse(params[:starts_at]) if params[:starts_at].present?
    rescue ArgumentError
      nil
    end

    def requested_date
      Date.iso8601(params[:date]) if params[:date].present?
    rescue Date::Error
      nil
    end
end
