class CreateEvents < ActiveRecord::Migration[8.0]
  def change
    create_table :events do |t|
      t.references :goal, null: false, foreign_key: true
      t.date :date, null: false
      t.decimal :txn, precision: 12, scale: 2, null: false
      t.boolean :sim, null: false, default: false

      t.timestamps
    end

    add_index :events, :date
  end
end

