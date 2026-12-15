# Northside Home Services — Job Tracker

A day-to-day job tracker for a small home-services company: office books and assigns work, technicians update jobs from the field, and the owner sees how the day is going.

Built for the Tradervue take-home with **Ruby on Rails 8.1** and **Hotwire** (Turbo + Stimulus).

![App demo](docs/demo.gif)

*Sign-in → day schedule → job preview → jobs list → job detail → customers → owner overview → technician “My jobs”.*

## How to run

**Requirements:** Ruby 3.4+, Node.js (already used by Tailwind), SQLite.

```bash
bundle install
bin/rails db:prepare
bin/rails db:seed
bin/dev
```

On Windows PowerShell, if `bin/dev` does not start (it needs a Unix shell + Foreman), run these in two terminals instead:

```powershell
ruby bin/rails server
ruby bin/rails tailwindcss:watch
```

Open [http://localhost:3000](http://localhost:3000).

Every seeded account uses password `password`:

| Role | Email |
| --- | --- |
| Owner | `owner@example.com` |
| Office | `office@example.com` (also `office2@example.com`) |
| Technician | `tech1@example.com` … `tech8@example.com` |

Run the test suites with:

```bash
# Backend models + controller/endpoint tests
bin/rails test

# Browser e2e workflows (Capybara + headless Chrome)
bin/rails test:system

# Stimulus frontend unit tests
npm install
npm test
```

Optional env vars: `APP_TIME_ZONE` (default Eastern), `COMPANY_NAME`, `COMPANY_PHONE`.

## Deploy (free Render demo)

The repo includes a [Render](https://render.com) Blueprint (`render.yaml`) that runs the Docker image on the **free** web plan.

1. Push `main` to GitHub (already configured for this repo).
2. Open the Blueprint link: [Deploy to Render](https://dashboard.render.com/blueprints/new?repo=https://github.com/jupiter-ai0211/TVue-home-assessment).
3. Sign in with GitHub, create the `tvue-job-tracker` service, and wait for the first build.

**Demo caveats:** free instances sleep after ~15 minutes idle (cold start ~1 minute), and the filesystem is ephemeral, so SQLite + seed data are recreated on each cold start. Log in with the same seeded accounts as local (`password`).

## What it does

- **Office / owner** — book a job for a customer, assign a technician, manage the day schedule (one column per technician). Overlapping bookings for the same technician are rejected.
- **Technicians** — phone-first “My jobs” view; advance a job with On the way → Start → Complete. They only see their own work.
- **Owner** — overview of today by status, who is on which job, late/unassigned work, week utilization, and recent activity.
- **Customers** — each job has a read-only public link (`/a/:token`) the office can text. It shows the arrival window and live status; no internal notes.

Schedule and overview pages subscribe with Turbo Streams (`turbo_stream_from :jobs`) so status changes refresh those screens without a full reload. Solid Cable is the Action Cable adapter — no Redis required for development.

## Assumptions

These are the decisions the brief left open:

1. **One company, one timezone.** No multi-tenant signup. Accounts are seeded (1 owner, 2 office, 8 technicians). The owner can do everything office can, plus the overview. Technicians cannot see other people’s jobs or change the schedule.
2. **A job** has a customer, optional technician, service address (copied from the customer on create, then editable), summary, start time, and duration. End time is start + duration. Unassigned jobs are allowed and surface on the schedule.
3. **Statuses:** `scheduled` → `en_route` → `in_progress` → `completed`, plus `cancelled`. Technicians walk the forward workflow on their own jobs. Office/owner can also cancel and re-open cancelled jobs to scheduled.
4. **Overlap rule:** the same technician cannot have two non-cancelled jobs whose time ranges intersect. Cancelled jobs do not block the calendar. The check runs when the booking itself changes (create, reschedule, reassign), not when a technician only updates status.
5. **Activity log:** each status change records who, when, from, and to (optional note). Completing a job can attach completion notes.
6. **Out of scope for v1:** invoicing, SMS/email send, maps/routing, skills matching, recurring contracts, parts inventory, customer self-booking, multi-location.

## What I’d do next

- SMS when a tech marks en route (Twilio) using the same public appointment link.
- Soft arrival windows (“2–4 pm”) instead of exact start times when that matches how the office sells jobs.
- Skills / job-type matching so booking suggests available technicians.
- Export / simple P&L view for the owner (completed jobs × flat rates).
- Deploy to a host with PostgreSQL (Fly.io or Render) so the demo link survives restarts; SQLite is intentional for local run simplicity.

## How I used AI

I used Cursor (Composer) heavily across the whole build:

1. **Brief → plan** — analyzed the PDF, scoped the three roles, wrote assumptions, and chose the stack (Rails 8.1 + Hotwire + SQLite + Tailwind) before writing application code.
2. **Environment** — installed Ruby 3.4 with the MSYS2 DevKit and Rails 8.1.4.1 on Windows via winget / gem.
3. **Implementation** — generated and iterated models (`User`, `Customer`, `Job`, `StatusChange`), overlap validation, role-based controllers, schedule/my-jobs/overview/appointment views, Turbo Stream refreshes, seeds, and Minitest coverage (43 tests).
4. **Review loop** — ran `bin/rails test` and `db:seed`, fixed failures, and tightened authorization and schedule UX.

I can explain and change any of this code. AI session transcripts / exports from this Cursor chat will be included with the submission as required by the brief.

## Project layout (worth knowing in the interview)

| Path | Role |
| --- | --- |
| `app/models/job.rb` | Overlap validation, status workflow, broadcasts |
| `app/controllers/concerns/authorization.rb` | Role gates (`require_role`, staff vs technician) |
| `app/controllers/schedules_controller.rb` | Day board |
| `app/controllers/my_jobs_controller.rb` | Technician today / upcoming |
| `app/controllers/overviews_controller.rb` | Owner dashboard |
| `app/controllers/appointments_controller.rb` | Public customer page |
| `db/seeds.rb` | Demo company with ~3 weeks of history relative to “today” |
