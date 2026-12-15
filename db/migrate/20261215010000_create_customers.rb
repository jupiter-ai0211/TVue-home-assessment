class CreateCustomers < ActiveRecord::Migration[8.1]
  def change
    create_table :customers do |t|
      t.string :name, null: false
      t.string :phone
      t.string :email
      t.string :address
      t.text :notes

      t.timestamps
    end
    add_index :customers, :name
  end
end
