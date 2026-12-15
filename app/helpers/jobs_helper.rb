module JobsHelper
  STATUS_ACTIONS = {
    "en_route" => "On my way",
    "in_progress" => "Start job",
    "completed" => "Complete job",
    "cancelled" => "Cancel job",
    "scheduled" => "Reopen job"
  }.freeze

  def status_badge(job)
    safe_join([
      tag.span(job.status_label, class: "badge-#{job.status}"),
      (tag.span("Late", class: "badge-late") if job.late?)
    ].compact, " ")
  end

  def status_action_label(status)
    STATUS_ACTIONS.fetch(status, Job.status_label(status))
  end

  def status_action_class(status, primary:)
    if status == "cancelled" then "btn-danger"
    elsif primary then "btn-primary"
    else "btn-secondary"
    end
  end

  def duration_options
    Job::DURATIONS.map { |minutes| [ format_duration(minutes), minutes ] }
  end

  def status_change_sentence(change)
    who = change.user.name
    if change.from_status.nil?
      "#{who} booked the job"
    else
      "#{who} changed #{Job.status_label(change.from_status).downcase} → #{Job.status_label(change.to_status).downcase}"
    end
  end
end
