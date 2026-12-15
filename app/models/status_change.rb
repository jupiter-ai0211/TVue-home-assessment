class StatusChange < ApplicationRecord
  belongs_to :job
  belongs_to :user

  validates :to_status, inclusion: { in: Job.statuses.keys }

  scope :recent, -> { order(created_at: :desc) }
end
