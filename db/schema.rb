# This file is auto-generated from the current state of the database. Instead
# of editing this file, please use the migrations feature of Active Record to
# incrementally modify your database, and then regenerate this schema definition.
#
# This file is the source Rails uses to define your schema when running `bin/rails
# db:schema:load`. When creating a new database, `bin/rails db:schema:load` tends to
# be faster and is potentially less error prone than running all of your
# migrations from scratch. Old migrations may fail to apply correctly if those
# migrations use external dependencies or application code.
#
# It's strongly recommended that you check this file into your version control system.

ActiveRecord::Schema[8.1].define(version: 2026_12_15_022111) do
  create_table "customers", force: :cascade do |t|
    t.string "name", null: false
    t.string "phone"
    t.string "email"
    t.string "address"
    t.text "notes"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.datetime "deleted_at"
    t.index ["deleted_at"], name: "index_customers_on_deleted_at"
    t.index ["name"], name: "index_customers_on_name"
  end

  create_table "jobs", force: :cascade do |t|
    t.integer "customer_id", null: false
    t.integer "technician_id"
    t.integer "booked_by_id", null: false
    t.string "summary", null: false
    t.text "details"
    t.string "address", null: false
    t.datetime "starts_at", null: false
    t.integer "duration_minutes", default: 60, null: false
    t.datetime "ends_at", null: false
    t.string "status", default: "scheduled", null: false
    t.text "completion_notes"
    t.string "public_token", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.datetime "deleted_at"
    t.index ["booked_by_id"], name: "index_jobs_on_booked_by_id"
    t.index ["customer_id"], name: "index_jobs_on_customer_id"
    t.index ["deleted_at"], name: "index_jobs_on_deleted_at"
    t.index ["public_token"], name: "index_jobs_on_public_token", unique: true
    t.index ["starts_at"], name: "index_jobs_on_starts_at"
    t.index ["status"], name: "index_jobs_on_status"
    t.index ["technician_id", "starts_at"], name: "index_jobs_on_technician_id_and_starts_at"
    t.index ["technician_id"], name: "index_jobs_on_technician_id"
  end

  create_table "sessions", force: :cascade do |t|
    t.integer "user_id", null: false
    t.string "ip_address"
    t.string "user_agent"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["user_id"], name: "index_sessions_on_user_id"
  end

  create_table "status_changes", force: :cascade do |t|
    t.integer "job_id", null: false
    t.integer "user_id", null: false
    t.string "from_status"
    t.string "to_status", null: false
    t.text "note"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["created_at"], name: "index_status_changes_on_created_at"
    t.index ["job_id"], name: "index_status_changes_on_job_id"
    t.index ["user_id"], name: "index_status_changes_on_user_id"
  end

  create_table "users", force: :cascade do |t|
    t.string "name", null: false
    t.string "email_address", null: false
    t.string "password_digest", null: false
    t.string "role", default: "technician", null: false
    t.string "phone"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.datetime "deleted_at"
    t.index ["deleted_at"], name: "index_users_on_deleted_at"
    t.index ["email_address"], name: "index_users_on_email_address_kept", unique: true, where: "deleted_at IS NULL"
    t.index ["role"], name: "index_users_on_role"
  end

  add_foreign_key "jobs", "customers"
  add_foreign_key "jobs", "users", column: "booked_by_id"
  add_foreign_key "jobs", "users", column: "technician_id"
  add_foreign_key "sessions", "users"
  add_foreign_key "status_changes", "jobs"
  add_foreign_key "status_changes", "users"
end
