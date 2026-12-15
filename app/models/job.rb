class Job < ApplicationRecord
  include SoftDeletable

  DURATIONS = [ 30, 45, 60, 90, 120, 180, 240, 360, 480 ].freeze
  ACTIVE_STATUSES = %w[scheduled en_route in_progress].freeze

  # The field workflow a technician walks a job through.
  WORKFLOW = {
    "scheduled" => %w[en_route in_progress],
    "en_route" => %w[in_progress],
    "in_progress" => %w[completed]
  }.freeze

  # Keep associations readable even if related records were soft-deleted.
  belongs_to :customer, -> { with_discarded }
  belongs_to :technician, -> { with_discarded }, class_name: "User", optional: true
  belongs_to :booked_by, -> { with_discarded }, class_name: "User"
  has_many :status_changes, -> { order(:created_at, :id) }, dependent: :destroy, inverse_of: :job

  has_secure_token :public_token, length: 24

  enum :status, {
    scheduled: "scheduled",
    en_route: "en_route",
    in_progress: "in_progress",
    completed: "completed",
    cancelled: "cancelled"
  }, validate: true

  before_validation :derive_ends_at
  before_validation :default_address_from_customer, on: :create

  validates :summary, :address, :starts_at, presence: true
  validates :duration_minutes, numericality: { only_integer: true, greater_than: 0, less_than_or_equal_to: 12 * 60 }
  validates :technician, presence: { message: "must be assigned before work starts" }, unless: -> { scheduled? || cancelled? }
  validate :technician_has_technician_role
  validate :technician_available, if: :schedule_changing?

  after_create :record_booking
  after_commit :broadcast_schedule_change

  scope :chronological, -> { order(:starts_at, :id) }
  scope :not_cancelled, -> { where.not(status: :cancelled) }
  scope :active, -> { where(status: ACTIVE_STATUSES) }
  scope :unassigned, -> { where(technician_id: nil) }
  scope :on_day, ->(date) { where(starts_at: date.all_day) }
  scope :overlapping, ->(from, to) { where("jobs.starts_at < ? AND jobs.ends_at > ?", to, from) }
  scope :late, -> { scheduled.where(starts_at: ...Time.current) }

  def self.status_label(status)
    status.to_s.humanize
  end

  def status_label
    self.class.status_label(status)
  end

  def active?
    ACTIVE_STATUSES.include?(status)
  end

  # Booked to start already, but the technician hasn't headed out or started.
  def late?
    scheduled? && starts_at.past?
  end

  def assigned_to?(user)
    technician_id.present? && technician_id == user&.id
  end

  def visible_to?(user)
    user.staff? || assigned_to?(user)
  end

  def allowed_statuses_for(user)
    if user.staff?
      options = WORKFLOW.fetch(status, []).dup
      options << "cancelled" if active?
      options << "scheduled" if cancelled?
      options
    elsif assigned_to?(user)
      WORKFLOW.fetch(status, [])
    else
      []
    end
  end

  # Moves the job to a new status on behalf of a user and records who did it.
  # Returns false (with errors on the job) if the user may not make that change.
  def change_status(new_status, by:, note: nil)
    new_status = new_status.to_s
    unless allowed_statuses_for(by).include?(new_status)
      errors.add(:status, "can't go from #{status_label} to #{self.class.status_label(new_status)}")
      return false
    end

    transaction do
      from = status
      self.status = new_status
      self.completion_notes = note.strip if completed? && note.present?
      save!
      status_changes.create!(user: by, from_status: from, to_status: new_status, note: note.presence)
    end
    true
  rescue ActiveRecord::RecordInvalid
    self.status = status_in_database
    false
  end

  # Jobs that would clash with this one for the same technician.
  def conflicting_jobs
    return Job.none if technician_id.blank? || starts_at.blank? || ends_at.blank? || cancelled?

    Job.not_cancelled
       .where(technician_id: technician_id)
       .where.not(id: id)
       .overlapping(starts_at, ends_at)
       .includes(:customer)
       .chronological
  end

  private
    def derive_ends_at
      self.ends_at = starts_at + duration_minutes.to_i.minutes if starts_at.present?
    end

    def default_address_from_customer
      self.address = customer.address if address.blank? && customer
    end

    def technician_has_technician_role
      errors.add(:technician, "must be a technician") if technician && !technician.technician?
    end

    # Only re-check availability when the booking itself moves, so a technician
    # can always update the status of a job they're standing in.
    def schedule_changing?
      new_record? ||
        will_save_change_to_starts_at? ||
        will_save_change_to_ends_at? ||
        will_save_change_to_technician_id? ||
        (will_save_change_to_status? && status_in_database == "cancelled")
    end

    def technician_available
      clash = conflicting_jobs.first
      return unless clash

      errors.add(:technician,
        "#{technician.name} is already booked " \
        "#{clash.starts_at.strftime('%-l:%M %p')}–#{clash.ends_at.strftime('%-l:%M %p')} " \
        "on #{clash.starts_at.strftime('%a %b %-d')} (#{clash.customer.name})")
    end

    def record_booking
      status_changes.create!(user: booked_by, to_status: status)
    end

    def broadcast_schedule_change
      broadcast_refresh_to :jobs
    end
end
