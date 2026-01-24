class GoalsController < ApplicationController
  before_action :authenticate_user!
  before_action :set_goal, only: [:show, :update]

  def dashboard
    @goal = current_user.goals.order(created_at: :desc).first_or_create!(goal_amount: 0)
    load_events
    render :show
  end

  def show
    load_events
  end

  def update
    if @goal.update(goal_params)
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
        format.html { redirect_to goal_path(@goal), notice: "Goal updated." }
      end
    else
      load_events
      render :show, status: :unprocessable_entity
    end
  end

  private

  def set_goal
    @goal = current_user.goals.find(params[:id])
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

  def goal_params
    params.require(:goal).permit(:goal_amount, :paycheck_amount, :paycheck_frequency_days)
  end

end

