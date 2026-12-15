class User < ApplicationRecord
  include SoftDeletable

  has_secure_password
  has_many :sessions, dependent: :destroy
  has_many :assigned_jobs, class_name: "Job", foreign_key: :technician_id, inverse_of: :technician, dependent: :restrict_with_error
  has_many :booked_jobs, class_name: "Job", foreign_key: :booked_by_id, inverse_of: :booked_by, dependent: :restrict_with_error
  has_many :status_changes, dependent: :restrict_with_error

  enum :role, { office: "office", technician: "technician", owner: "owner" }, validate: true

  normalizes :email_address, with: ->(e) { e.strip.downcase }

  validates :name, presence: true
  validates :email_address, presence: true, uniqueness: { conditions: -> { kept } }, format: { with: URI::MailTo::EMAIL_REGEXP }
  validate :no_open_jobs_when_leaving_technician_role, on: :update

  scope :alphabetical, -> { order(:name) }

  # Office staff and the owner run the schedule; technicians only work their own jobs.
  def staff?
    office? || owner?
  end

  def first_name
    name.split.first
  end

  private
    def before_discard
      if assigned_jobs.active.exists?
        errors.add(:base, "can't delete while #{name} still has open jobs; reassign or finish them first")
        return false
      end

      sessions.destroy_all
      true
    end

    def no_open_jobs_when_leaving_technician_role
      return unless will_save_change_to_role? && role_in_database == "technician"

      if assigned_jobs.active.exists?
        errors.add(:role, "can't change while #{name} still has open jobs; reassign them first")
      end
    end
end

