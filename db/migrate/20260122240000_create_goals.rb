class CreateGoals < ActiveRecord::Migration[8.0]
  def change
    create_table :goals do |t|
      t.references :user, null: false, foreign_key: true
      t.decimal :goal_amount, precision: 12, scale: 2, null: false, default: 0

      t.timestamps
    end
  end
end

