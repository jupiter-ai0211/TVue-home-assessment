class Customer < ApplicationRecord
  include SoftDeletable

  has_many :jobs, dependent: :restrict_with_error

  normalizes :email, with: ->(e) { e.strip.downcase.presence }
  normalizes :phone, :address, with: ->(v) { v.strip.presence }

  validates :name, presence: true
  validates :email, format: { with: URI::MailTo::EMAIL_REGEXP }, allow_blank: true
  validates :phone, presence: true, if: -> { email.blank? }

  scope :alphabetical, -> { order(:name) }

  def self.search(query)
    return all if query.blank?

    term = "%#{sanitize_sql_like(query.strip)}%"
    where("name LIKE :term OR phone LIKE :term OR email LIKE :term OR address LIKE :term", term: term)
  end
end
