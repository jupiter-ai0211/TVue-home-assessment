class HomeController < ApplicationController
  def show
    case current_user.role
    when "owner" then redirect_to overview_path
    when "office" then redirect_to schedule_path
    else redirect_to my_jobs_path
    end
  end
end
