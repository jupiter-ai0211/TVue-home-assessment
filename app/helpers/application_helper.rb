module ApplicationHelper
  def nav_link(label, path)
    active = current_page?(path) || (path != root_path && request.path.start_with?(path))
    link_to label, path, class: class_names("nav-link", "nav-link-active" => active)
  end

  def phone_link(phone, **options)
    return if phone.blank?

    link_to phone, "tel:#{phone.gsub(/[^\d+]/, '')}", **options
  end

  def format_time(time)
    time.strftime("%-l:%M %p")
  end

  # "9:00 – 10:30 AM", or "11:00 AM – 1:00 PM" when it crosses noon.
  def time_window(starts_at, ends_at)
    if starts_at.strftime("%p") == ends_at.strftime("%p")
      "#{starts_at.strftime('%-l:%M')} – #{format_time(ends_at)}"
    else
      "#{format_time(starts_at)} – #{format_time(ends_at)}"
    end
  end

  def format_day(date)
    date = date.to_date
    if date == Date.current then "Today"
    elsif date == Date.current + 1 then "Tomorrow"
    elsif date == Date.current - 1 then "Yesterday"
    else date.strftime("%a %b %-d")
    end
  end

  def format_duration(minutes)
    hours, mins = minutes.divmod(60)
    [ ("#{hours}h" if hours.positive?), ("#{mins}m" if mins.positive?) ].compact.join(" ")
  end
end
