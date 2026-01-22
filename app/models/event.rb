class Event < ApplicationRecord
  belongs_to :goal

  validates :date, presence: true
  validates :txn, presence: true, numericality: true
end

