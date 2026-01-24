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
                actual_velocity_daily: @actual_velocity_daily,
                projected_velocity_daily: @projected_velocity_daily,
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
                actual_velocity_daily: @actual_velocity_daily,
                projected_velocity_daily: @projected_velocity_daily,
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
              actual_velocity_daily: @actual_velocity_daily,
              projected_velocity_daily: @projected_velocity_daily,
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
    projection = GoalProjection.call(
      events: @events,
      goal_amount: @goal.goal_amount,
      paycheck_amount: @goal.paycheck_amount,
      paycheck_frequency_days: @goal.paycheck_frequency_days
    )
    @actual_total = projection.actual_total
    @simulated_total = projection.simulated_total
    @projected_total = projection.projected_total
    @actual_velocity_daily = projection.actual_velocity_daily
    @projected_velocity_daily = projection.projected_velocity_daily
    @actual_projected_goal_date = projection.actual_projected_goal_date
    @projected_goal_date = projection.projected_goal_date
    @projected_goal_delta_days = projection.projected_goal_delta_days
  end

  def event_params
    params.require(:event).permit(:date, :txn, :sim)
  end

end

