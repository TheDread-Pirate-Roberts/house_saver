class Goal < ApplicationRecord
  belongs_to :user
  has_many :events, dependent: :destroy

  validates :goal_amount, numericality: { greater_than_or_equal_to: 0 }
end

