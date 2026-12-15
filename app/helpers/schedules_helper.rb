module SchedulesHelper
  PIXELS_PER_MINUTE = 1.2

  def schedule_height(hours)
    ((hours.last - hours.first) * 60 * PIXELS_PER_MINUTE).round
  end

  def schedule_offset(time, day_start, hours)
    minutes = ((time - day_start) / 60.0).clamp(0, (hours.last - hours.first) * 60)
    (minutes * PIXELS_PER_MINUTE).round
  end

  # Absolute position of a job block inside a technician's column.
  def schedule_block_style(job, day_start, hours)
    top = schedule_offset(job.starts_at, day_start, hours)
    bottom = schedule_offset(job.ends_at, day_start, hours)
    "top: #{top}px; height: #{[ bottom - top, 26 ].max}px;"
  end

  def hour_label(hour)
    Time.current.change(hour: hour % 24).strftime("%-l %p")
  end
end
