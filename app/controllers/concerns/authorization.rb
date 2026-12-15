module Authorization
  extend ActiveSupport::Concern

  class NotAuthorized < StandardError; end

  included do
    helper_method :current_user
    rescue_from NotAuthorized, with: :deny_access
  end

  class_methods do
    def require_role(*roles, **options)
      before_action(**options) { authorize! roles.any? { |role| current_user.public_send("#{role}?") } }
    end
  end

  private
    def current_user
      Current.user
    end

    def authorize!(allowed)
      raise NotAuthorized unless allowed
    end

    def deny_access
      respond_to do |format|
        format.html { redirect_to root_path, alert: "You don't have access to that page." }
        format.any { head :forbidden }
      end
    end
end
