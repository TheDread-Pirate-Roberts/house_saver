class EventsController < ApplicationController
  before_action :authenticate_user!
  before_action :set_goal
  before_action :set_event, only: [:update, :destroy]

  def create
    @event = @goal.events.new(event_params)

    if @event.save
      load_events
      respond_to do |format|
        format.turbo_stream do
          render turbo_stream: [
            turbo_stream.update(
              "goal_summary",
              partial: "goals/summary",
              locals: {
                goal: @goal,
                events: @events,
                actual_total: @actual_total,
                simulated_total: @simulated_total,
                projected_total: @projected_total,
                actual_velocity_monthly: @actual_velocity_monthly,
                actual_projected_goal_date: @actual_projected_goal_date,
                projected_goal_date: @projected_goal_date,
                projected_goal_delta_days: @projected_goal_delta_days
              }
            ),
            turbo_stream.update(
              "goal_events",
              partial: "goals/events_panel",
              locals: { goal: @goal, events: @events }
            )
          ]
        end
        format.html { redirect_to goal_path(@goal), notice: "Event added." }
      end
    else
      load_events
      render "goals/show", status: :unprocessable_entity
    end
  end

  def update
    if @event.update(event_params)
      load_events
      respond_to do |format|
        format.turbo_stream do
          render turbo_stream: [
            turbo_stream.update(
              "goal_summary",
              partial: "goals/summary",
              locals: {
                goal: @goal,
                events: @events,
                actual_total: @actual_total,
                simulated_total: @simulated_total,
                projected_total: @projected_total,
                actual_velocity_monthly: @actual_velocity_monthly,
                actual_projected_goal_date: @actual_projected_goal_date,
                projected_goal_date: @projected_goal_date,
                projected_goal_delta_days: @projected_goal_delta_days
              }
            ),
            turbo_stream.update(
              "goal_events",
              partial: "goals/events_panel",
              locals: { goal: @goal, events: @events }
            )
          ]
        end
        format.html { redirect_to goal_path(@goal), notice: "Event updated." }
      end
    else
      load_events
      render "goals/show", status: :unprocessable_entity
    end
  end

  def destroy
    @event.destroy
    load_events

    respond_to do |format|
      format.turbo_stream do
        render turbo_stream: [
          turbo_stream.update(
            "goal_summary",
            partial: "goals/summary",
            locals: {
              goal: @goal,
              events: @events,
              actual_total: @actual_total,
              simulated_total: @simulated_total,
              projected_total: @projected_total,
              actual_velocity_monthly: @actual_velocity_monthly,
              actual_projected_goal_date: @actual_projected_goal_date,
              projected_goal_date: @projected_goal_date,
              projected_goal_delta_days: @projected_goal_delta_days
            }
          ),
          turbo_stream.update(
            "goal_events",
            partial: "goals/events_panel",
            locals: { goal: @goal, events: @events }
          )
        ]
      end
      format.html { redirect_to goal_path(@goal), notice: "Event removed." }
    end
  end

  private

  def set_goal
    @goal = current_user.goals.find(params[:goal_id])
  end

  def set_event
    @event = @goal.events.find(params[:id])
  end

  def load_events
    @events = @goal.events.order(date: :asc, created_at: :asc)
    actual_events = @events.where(sim: false)
    @actual_total = actual_events.sum(:txn)
    @simulated_total = @events.where(sim: true).sum(:txn)
    @projected_total = @actual_total + @simulated_total
    @actual_velocity_monthly = calculate_monthly_velocity(actual_events)
    projected_velocity_monthly = calculate_monthly_velocity(@events)
    @actual_projected_goal_date = calculate_projected_goal_date(@actual_velocity_monthly, @actual_total)
    @projected_goal_date = calculate_projected_goal_date(projected_velocity_monthly, @projected_total)
    @projected_goal_delta_days = calculate_goal_delta_days(@actual_projected_goal_date, @projected_goal_date)
  end

  def event_params
    params.require(:event).permit(:date, :txn, :sim)
  end

  def calculate_monthly_velocity(events_scope)
    events = events_scope.to_a
    return nil if events.size < 2

    first = events.first
    last = events.last
    days = [(last.date - first.date).to_i, 1].max
    return nil if days <= 0

    total = events.sum { |event| event.txn.to_f }
    monthly = (total / days) * 30
    monthly.round(2)
  end

  def calculate_projected_goal_date(velocity_monthly, current_total)
    return nil if velocity_monthly.blank? || velocity_monthly <= 0

    remaining = @goal.goal_amount.to_f - current_total.to_f
    return Date.current if remaining <= 0

    daily_velocity = velocity_monthly / 30.0
    return nil if daily_velocity <= 0

    days_to_goal = (remaining / daily_velocity).ceil
    Date.current + days_to_goal
  end

  def calculate_goal_delta_days(actual_date, projected_date)
    return nil if actual_date.blank? || projected_date.blank?

    (projected_date - actual_date).to_i
  end
end

