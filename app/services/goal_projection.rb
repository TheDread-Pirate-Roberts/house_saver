class GoalProjection
  Result = Struct.new(
    :actual_total,
    :simulated_total,
    :projected_total,
    :actual_velocity_daily,
    :projected_velocity_daily,
    :actual_projected_goal_date,
    :projected_goal_date,
    :projected_goal_delta_days,
    keyword_init: true
  )

  def self.call(events:, goal_amount:, paycheck_amount: nil, paycheck_frequency_days: nil, today: Date.current)
    events = events.to_a
    cadence_velocity = cadence_velocity_daily(paycheck_amount, paycheck_frequency_days)
    actual_stats = actual_metrics(events, goal_amount, today, include_sim: false, cadence_velocity: cadence_velocity)
    projected_stats = actual_metrics(events, goal_amount, today, include_sim: true, cadence_velocity: cadence_velocity)
    projected_total = projected_stats[:total]
    simulated_total = projected_total - actual_stats[:total]
    projected_goal_date = projected_goal_date(actual_stats[:velocity_daily], projected_total, goal_amount, today)

    Result.new(
      actual_total: actual_stats[:total],
      simulated_total: simulated_total,
      projected_total: projected_total,
      actual_velocity_daily: actual_stats[:velocity_daily],
      projected_velocity_daily: actual_stats[:velocity_daily],
      actual_projected_goal_date: actual_stats[:projected_goal_date],
      projected_goal_date: projected_goal_date,
      projected_goal_delta_days: goal_delta_days(actual_stats[:projected_goal_date], projected_goal_date)
    )
  end

  def self.actual_metrics(events, goal_amount, today, include_sim:, cadence_velocity:)
    filtered_events = include_sim ? events : events.reject(&:sim)
    total = sum_txn(filtered_events)
    velocity_daily = cadence_velocity || daily_velocity(filtered_events, include_negatives: false)
    projected_goal_date = projected_goal_date(velocity_daily, total, goal_amount, today)

    {
      total: total,
      velocity_daily: velocity_daily,
      projected_goal_date: projected_goal_date
    }
  end

  def self.daily_velocity(events, include_negatives:)
    events = events.to_a
    return nil if events.size < 2

    sorted = events.sort_by(&:date)
    first = sorted.first
    last = sorted.last
    range_days = [(last.date - first.date).to_i, 1].max
    return nil if range_days <= 0

    total = include_negatives ? sum_txn(events) : sum_positive_txn(events)
    (total.to_f / range_days.to_f).round(2)
  end

  def self.projected_goal_date(velocity_daily, current_total, goal_amount, today)
    return nil if velocity_daily.blank? || velocity_daily <= 0

    remaining = goal_amount.to_f - current_total.to_f
    return today if remaining <= 0

    days_to_goal = (remaining / velocity_daily).ceil
    today + days_to_goal
  end

  def self.goal_delta_days(actual_date, projected_date)
    return nil if actual_date.blank? || projected_date.blank?

    (projected_date - actual_date).to_i
  end

  def self.sum_txn(events)
    events.sum { |event| event.txn.to_f }
  end

  def self.cadence_velocity_daily(paycheck_amount, paycheck_frequency_days)
    return nil if paycheck_amount.blank? || paycheck_frequency_days.blank?

    amount = paycheck_amount.to_f
    days = paycheck_frequency_days.to_i
    return nil if amount <= 0 || days <= 0

    (amount / days.to_f).round(2)
  end

  def self.sum_positive_txn(events)
    events.sum { |event| [event.txn.to_f, 0].max }
  end

  private_class_method :actual_metrics, :daily_velocity, :projected_goal_date, :goal_delta_days, :sum_txn, :sum_positive_txn, :cadence_velocity_daily
end
