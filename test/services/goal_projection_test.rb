require "test_helper"

class GoalProjectionTest < Minitest::Test
  include ActiveSupport::Testing::TimeHelpers

  EventStub = Struct.new(:date, :txn, :sim, keyword_init: true)

  def test_baseline_projection_without_simulated_events
    travel_to Date.new(2026, 1, 1) do
      events = [
        EventStub.new(date: Date.new(2025, 12, 1), txn: 1000, sim: false),
        EventStub.new(date: Date.new(2025, 12, 31), txn: 2000, sim: false)
      ]

      projection = GoalProjection.call(events: events, goal_amount: 6000)

      assert_equal 3000.0, projection.actual_total
      assert_equal 0.0, projection.simulated_total
      assert_equal 3000.0, projection.projected_total
      assert_equal 3000.0, projection.actual_velocity_monthly
      assert_equal 3000.0, projection.projected_velocity_monthly
      assert_equal Date.new(2026, 1, 31), projection.actual_projected_goal_date
      assert_equal Date.new(2026, 1, 31), projection.projected_goal_date
      assert_equal 0, projection.projected_goal_delta_days
    end
  end

  def test_simulated_deposit_accelerates_the_projected_date
    travel_to Date.new(2026, 1, 1) do
      events = [
        EventStub.new(date: Date.new(2025, 12, 1), txn: 1000, sim: false),
        EventStub.new(date: Date.new(2025, 12, 31), txn: 2000, sim: false),
        EventStub.new(date: Date.new(2025, 12, 31), txn: 1500, sim: true)
      ]

      projection = GoalProjection.call(events: events, goal_amount: 6000)

      assert_equal 3000.0, projection.actual_total
      assert_equal 1500.0, projection.simulated_total
      assert_equal 4500.0, projection.projected_total
      assert_equal 3000.0, projection.actual_velocity_monthly
      assert_equal 4500.0, projection.projected_velocity_monthly
      assert_equal Date.new(2026, 1, 31), projection.actual_projected_goal_date
      assert_equal Date.new(2026, 1, 16), projection.projected_goal_date
      assert_equal(-15, projection.projected_goal_delta_days)
    end
  end

  def test_simulated_withdrawal_pushes_the_projected_date_out
    travel_to Date.new(2026, 1, 30) do
      events = [
        EventStub.new(date: Date.new(2025, 11, 5), txn: 700.00, sim: false),
        EventStub.new(date: Date.new(2025, 11, 7), txn: 4_580.37, sim: false),
        EventStub.new(date: Date.new(2025, 11, 21), txn: 4_872.00, sim: false),
        EventStub.new(date: Date.new(2025, 11, 26), txn: -2_000.00, sim: false),
        EventStub.new(date: Date.new(2025, 12, 5), txn: 4_580.37, sim: false),
        EventStub.new(date: Date.new(2025, 12, 19), txn: 6_881.02, sim: false),
        EventStub.new(date: Date.new(2025, 12, 22), txn: -800.00, sim: false),
        EventStub.new(date: Date.new(2026, 1, 1), txn: 4_600.01, sim: false),
        EventStub.new(date: Date.new(2026, 1, 16), txn: 4_907.09, sim: false),
        EventStub.new(date: Date.new(2026, 1, 30), txn: -2_000.00, sim: true)
      ]

      projection = GoalProjection.call(events: events, goal_amount: 100_000)

      assert_equal 28_320.86, projection.actual_total
      assert_equal(-2_000.0, projection.simulated_total)
      assert_equal 26_320.86, projection.projected_total
      assert_equal 9_879.37, projection.actual_velocity_monthly
      assert_equal 9_181.7, projection.projected_velocity_monthly
      assert_equal 6, projection.projected_goal_delta_days
    end
  end
end

