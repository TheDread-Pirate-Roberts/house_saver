class EventsController < ApplicationController
  before_action :authenticate_user!
  before_action :set_goal

  def create
    @event = @goal.events.new(event_params)

    if @event.save
      load_events
      respond_to do |format|
        format.turbo_stream do
          render turbo_stream: [
            turbo_stream.replace(
              "goal_summary",
              partial: "goals/summary",
              locals: { goal: @goal, events: @events, current_total: @current_total }
            ),
            turbo_stream.replace(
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

  def destroy
    @event = @goal.events.find(params[:id])
    @event.destroy
    load_events

    respond_to do |format|
      format.turbo_stream do
        render turbo_stream: [
          turbo_stream.replace(
            "goal_summary",
            partial: "goals/summary",
            locals: { goal: @goal, events: @events, current_total: @current_total }
          ),
          turbo_stream.replace(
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

  def load_events
    @events = @goal.events.order(date: :asc, created_at: :asc)
    @current_total = @events.sum(:txn)
  end

  def event_params
    params.require(:event).permit(:date, :txn, :sim)
  end
end

