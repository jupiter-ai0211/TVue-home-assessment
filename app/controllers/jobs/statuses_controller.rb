class Jobs::StatusesController < ApplicationController
  def update
    @job = Job.find(params[:job_id])
    authorize! @job.visible_to?(current_user)

    if @job.change_status(params[:status], by: current_user, note: params[:note])
      redirect_back_or_to @job, notice: "#{@job.summary} is now #{@job.status_label.downcase}."
    else
      redirect_back_or_to @job, alert: @job.errors.full_messages.to_sentence
    end
  end
end
