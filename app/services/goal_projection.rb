class GoalProjection
  Result = Struct.new(
    :actual_total,
    :simulated_total,
    :projected_total,
    :actual_velocity_monthly,
    :projected_velocity_monthly,
    :actual_projected_goal_date,
    :projected_goal_date,
    :projected_goal_delta_days,
    keyword_init: true
  )

  def self.call(events:, goal_amount:, today: Date.current)
    events = events.to_a
    actual_events = events.reject(&:sim)
    simulated_events = events.select(&:sim)

    actual_total = sum_txn(actual_events)
    simulated_total = sum_txn(simulated_events)
    projected_total = actual_total + simulated_total

    actual_velocity_monthly = monthly_velocity(actual_events, events)
    projected_velocity_monthly = monthly_velocity(events, events)

    actual_projected_goal_date = projected_goal_date(actual_velocity_monthly, actual_total, goal_amount, today)
    projected_goal_date = projected_goal_date(actual_velocity_monthly, projected_total, goal_amount, today)
    projected_goal_delta_days = goal_delta_days(actual_projected_goal_date, projected_goal_date)

    Result.new(
      actual_total: actual_total,
      simulated_total: simulated_total,
      projected_total: projected_total,
      actual_velocity_monthly: actual_velocity_monthly,
      projected_velocity_monthly: projected_velocity_monthly,
      actual_projected_goal_date: actual_projected_goal_date,
      projected_goal_date: projected_goal_date,
      projected_goal_delta_days: projected_goal_delta_days
    )
  end

  def self.monthly_velocity(total_events, range_events)
    total_events = total_events.to_a
    range_events = range_events.to_a
    return nil if total_events.empty? || range_events.size < 2

    sorted = range_events.sort_by(&:date)
    first = sorted.first
    last = sorted.last
    days = [(last.date - first.date).to_i, 1].max
    return nil if days <= 0

    total = sum_txn(total_events)
    monthly = (total / days.to_f) * 30
    monthly.round(2)
  end

  def self.projected_goal_date(velocity_monthly, current_total, goal_amount, today)
    return nil if velocity_monthly.blank? || velocity_monthly <= 0

    remaining = goal_amount.to_f - current_total.to_f
    return today if remaining <= 0

    daily_velocity = velocity_monthly / 30.0
    return nil if daily_velocity <= 0

    days_to_goal = (remaining / daily_velocity).ceil
    today + days_to_goal
  end

  def self.goal_delta_days(actual_date, projected_date)
    return nil if actual_date.blank? || projected_date.blank?

    (projected_date - actual_date).to_i
  end

  def self.sum_txn(events)
    events.sum { |event| event.txn.to_f }
  end

  private_class_method :monthly_velocity, :projected_goal_date, :goal_delta_days, :sum_txn
end

