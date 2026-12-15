class AddDeletedAtToMainRecords < ActiveRecord::Migration[8.1]
  def change
    add_column :jobs, :deleted_at, :datetime
    add_column :customers, :deleted_at, :datetime
    add_column :users, :deleted_at, :datetime

    add_index :jobs, :deleted_at
    add_index :customers, :deleted_at
    add_index :users, :deleted_at

    # Soft-deleted users free their email for reuse.
    remove_index :users, :email_address
    add_index :users, :email_address, unique: true, where: "deleted_at IS NULL",
              name: "index_users_on_email_address_kept"
  end
end
