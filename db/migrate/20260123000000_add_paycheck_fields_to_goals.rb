class AddPaycheckFieldsToGoals < ActiveRecord::Migration[8.0]
  def change
    add_column :goals, :paycheck_amount, :decimal, precision: 12, scale: 2
    add_column :goals, :paycheck_frequency_days, :integer
  end
end

