class StatusChange < ApplicationRecord
  belongs_to :job, -> { with_discarded }
  belongs_to :user, -> { with_discarded }

  validates :to_status, inclusion: { in: Job.statuses.keys }

  scope :recent, -> { order(created_at: :desc) }
end
