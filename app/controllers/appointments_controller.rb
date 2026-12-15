# The page behind the link the office texts to a customer. It's public, so it
# only shows what that customer already knows plus the live status.
class AppointmentsController < ApplicationController
  allow_unauthenticated_access
  rate_limit to: 30, within: 1.minute

  def show
    @job = Job.includes(:technician).find_by!(public_token: params[:token])
  end
end
