# Demo data: three weeks of history, today relative to the current time, and
# the coming week. Run with `bin/rails db:seed` (it replaces existing data).
#
# Every account's password is "password".

rng = Random.new(2026)
now = Time.current

FIRST_NAMES = %w[Olivia Liam Emma Noah Ava Elijah Sophia James Isabella Lucas Mia Henry Amelia Ethan Harper Mateo Evelyn Jack Abigail Owen Ella Wyatt Grace Leo Chloe Daniel Nora Sam Ruth Omar].freeze
LAST_NAMES = %w[Garcia Johnson Patel Nguyen Kowalski Brown Okafor Rossi Murphy Kim Silva Cohen Andersen Haddad Fischer Walsh Romero Bennett Ito Novak].freeze
STREETS = [ "Maple Ave", "Oak St", "Cedar Ln", "Birch Rd", "Lakeview Dr", "Elm St", "Willow Way", "Hillcrest Blvd", "Park Pl", "River Rd", "Sunset Ct", "Chestnut St" ].freeze
CUSTOMER_NOTES = [ "Gate code 4512.", "Large dog in the backyard, please knock first.", "Prefers morning appointments.", "Park on the street, driveway is shared.", "Elderly owner, call when 10 minutes away.", nil, nil, nil, nil ].freeze

JOB_TYPES = [
  [ "Leaking kitchen faucet", "Drips constantly under the sink. Bring a cartridge kit." ],
  [ "Water heater not heating", "Gas unit, about 12 years old. Pilot keeps going out." ],
  [ "AC not cooling", "Upstairs unit blowing warm air. Check refrigerant and capacitor." ],
  [ "Furnace annual service", "Routine tune-up and filter change." ],
  [ "Clogged main drain", "Basement floor drain backing up. Bring the auger." ],
  [ "Install ceiling fan", "Customer has the fan. Existing light fixture in the living room." ],
  [ "Breaker keeps tripping", "Kitchen circuit trips when microwave and kettle run together." ],
  [ "Replace garbage disposal", "Unit hums but doesn't spin. Customer wants a 3/4 HP replacement." ],
  [ "Running toilet", "Upstairs bathroom. Probably flapper or fill valve." ],
  [ "Thermostat replacement", "Upgrade to a smart thermostat, customer bought a Nest." ],
  [ "Dishwasher not draining", "Standing water after every cycle." ],
  [ "Outdoor outlet not working", "GFCI on the patio, no power." ],
  [ "Sump pump inspection", "Before the rainy season. Test the float and backup battery." ],
  [ "Low water pressure", "Whole house, started last week." ]
].freeze

COMPLETION_NOTES = [
  "Replaced the part, tested, all working.",
  "Fixed. Recommended a follow-up in 6 months.",
  "Cleared the blockage and ran water for 10 minutes, no backup.",
  "Done. Customer paid on site.",
  "Repaired and showed the customer how to reset it.",
  "Replaced unit, hauled away the old one."
].freeze

def advance(job, status, by:, at:, note: nil)
  job.change_status(status, by: by, note: note) || raise("Couldn't move job #{job.id} to #{status}: #{job.errors.full_messages.to_sentence}")
  job.status_changes.last.update_columns(created_at: at, updated_at: at)
end

Job.suppressing_turbo_broadcasts do
  ActiveRecord::Base.transaction do
    StatusChange.delete_all
    Job.delete_all
    Customer.delete_all
    Session.delete_all
    User.delete_all

    User.create!(name: "Dana Whitfield", email_address: "owner@example.com", password: "password", role: :owner, phone: "(555) 010-1000")
    office = [
      User.create!(name: "Priya Shah", email_address: "office@example.com", password: "password", role: :office, phone: "(555) 010-1001"),
      User.create!(name: "Marcus Lee", email_address: "office2@example.com", password: "password", role: :office, phone: "(555) 010-1002")
    ]
    technicians = [ "Carlos Mendez", "Jamie Taylor", "Ahmed Hassan", "Kelly O'Brien", "Tom Fischer", "Rosa Delgado", "Ben Carter", "Mei Lin" ].each_with_index.map do |name, i|
      User.create!(name: name, email_address: "tech#{i + 1}@example.com", password: "password", role: :technician, phone: "(555) 010-2#{format('%03d', i + 1)}")
    end
    running_late = technicians[2]

    customers = Array.new(45) do |i|
      name = "#{FIRST_NAMES[i % FIRST_NAMES.size]} #{LAST_NAMES[(i * 7) % LAST_NAMES.size]}"
      Customer.create!(
        name: name,
        phone: "(555) #{format('%03d', 200 + i)}-#{format('%04d', rng.rand(1000..9999))}",
        email: rng.rand < 0.7 ? "#{name.downcase.tr(' ', '.')}@example.com" : nil,
        address: "#{rng.rand(10..9800)} #{STREETS.sample(random: rng)}, Springfield",
        notes: CUSTOMER_NOTES.sample(random: rng)
      )
    end

    book = lambda do |technician:, starts_at:, duration:|
      summary, details = JOB_TYPES.sample(random: rng)
      booked_at = [ starts_at - rng.rand(1..9).days - rng.rand(0..8).hours, now - 1.hour ].min
      job = Job.create!(customer: customers.sample(random: rng), technician: technician, booked_by: office.sample(random: rng),
                        summary: summary, details: details, starts_at: starts_at, duration_minutes: duration)
      job.update_columns(created_at: booked_at, updated_at: booked_at)
      job.status_changes.first.update_columns(created_at: booked_at, updated_at: booked_at)
      job
    end

    work_through = lambda do |job, today:|
      tech = job.technician
      if !today && rng.rand < 0.07
        advance(job, :cancelled, by: office.sample(random: rng), at: job.starts_at - rng.rand(2..30).hours, note: "Customer rescheduled.")
        return
      end

      ended = job.ends_at + rng.rand(-10..15).minutes
      started = job.starts_at + rng.rand(-5..12).minutes

      if !today || ended < now
        advance(job, :en_route, by: tech, at: job.starts_at - 20.minutes)
        advance(job, :in_progress, by: tech, at: started)
        advance(job, :completed, by: tech, at: ended, note: COMPLETION_NOTES.sample(random: rng))
      elsif job.starts_at <= now
        return if tech == running_late
        advance(job, :en_route, by: tech, at: job.starts_at - 20.minutes)
        advance(job, :in_progress, by: tech, at: [ started, now ].min)
      elsif job.starts_at - now <= 40.minutes && tech != running_late
        advance(job, :en_route, by: tech, at: now - 5.minutes)
      end
    end

    (-21..7).each do |offset|
      date = Date.current + offset
      next if date.sunday?

      technicians.each do |technician|
        next if rng.rand < 0.1 # day off
        fill_rate = offset <= 1 ? 0.95 : 0.95 - (offset - 1) * 0.12

        slot = date.in_time_zone.change(hour: 8)
        loop do
          duration = [ 60, 60, 90, 90, 120, 180 ].sample(random: rng)
          break if slot + duration.minutes > date.in_time_zone.change(hour: 17, min: 30)

          if rng.rand < fill_rate
            job = book.call(technician: technician, starts_at: slot, duration: duration)
            work_through.call(job, today: offset.zero?) if offset <= 0
          end
          slot += (duration + [ 30, 30, 45, 60 ].sample(random: rng)).minutes
        end
      end

      # Calls taken but not yet given to anyone.
      if offset >= 0
        rng.rand(1..3).times do
          book.call(technician: nil, starts_at: date.in_time_zone.change(hour: rng.rand(9..15)), duration: [ 60, 90 ].sample(random: rng))
        end
      end
    end
  end
end

puts "Seeded #{User.count} users, #{Customer.count} customers, #{Job.count} jobs, #{StatusChange.count} status changes."
puts "Sign in as owner@example.com, office@example.com or tech1@example.com … tech8@example.com (password: password)."
