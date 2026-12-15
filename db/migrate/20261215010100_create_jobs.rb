class CreateJobs < ActiveRecord::Migration[8.1]
  def change
    create_table :jobs do |t|
      t.references :customer, null: false, foreign_key: true
      t.references :technician, foreign_key: { to_table: :users }
      t.references :booked_by, null: false, foreign_key: { to_table: :users }
      t.string :summary, null: false
      t.text :details
      t.string :address, null: false
      t.datetime :starts_at, null: false
      t.integer :duration_minutes, null: false, default: 60
      t.datetime :ends_at, null: false
      t.string :status, null: false, default: "scheduled"
      t.text :completion_notes
      t.string :public_token, null: false

      t.timestamps
    end
    add_index :jobs, [ :technician_id, :starts_at ]
    add_index :jobs, :starts_at
    add_index :jobs, :status
    add_index :jobs, :public_token, unique: true
  end
end
