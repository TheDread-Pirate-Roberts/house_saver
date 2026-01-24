class Goal < ApplicationRecord
  belongs_to :user
  has_many :events, dependent: :destroy

  validates :goal_amount, numericality: { greater_than_or_equal_to: 0 }
  validates :paycheck_amount, numericality: { greater_than: 0 }, allow_nil: true
  validates :paycheck_frequency_days, numericality: { only_integer: true, greater_than: 0 }, allow_nil: true
end

