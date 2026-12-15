module SoftDeletable
  extend ActiveSupport::Concern

  included do
    scope :kept, -> { where(deleted_at: nil) }
    scope :discarded, -> { where.not(deleted_at: nil) }
    scope :with_discarded, -> { unscope(where: :deleted_at) }

    # Hide soft-deleted rows from normal queries without erasing them.
    default_scope -> { kept }
  end

  def discarded?
    deleted_at.present?
  end

  def kept?
    !discarded?
  end

  def discard
    return true if discarded?
    return false unless before_discard

    update(deleted_at: Time.current)
  end

  def discard!
    discard || raise(ActiveRecord::RecordInvalid, self)
  end

  def undiscard
    return true if kept?

    update(deleted_at: nil)
  end

  private
    # Override in models that need guards (e.g. open jobs, self-delete).
    def before_discard
      true
    end
end
