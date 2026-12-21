class Web::IntelligenceController < Web::BaseController
  def forecast
    return unless current_project

    @report = DeliveryForecaster.new(
      project: current_project,
      override_velocity: params[:velocity],
      extra_scope: params[:extra_scope],
      weeks_window: params[:weeks]
    ).call
  end

  def burndown
    return unless current_project

    @sprints = current_project.sprints.order(created_at: :desc).to_a
    @sprint = if params[:sprint_id].present?
      @sprints.find { |s| s.id == params[:sprint_id].to_i }
    else
      @sprints.find { |s| s.status == "active" } || @sprints.first
    end

    return unless @sprint

    columns = current_project.columns.order(:position).to_a
    done_col_id = columns.size > 1 ? columns.last.id : nil
    @burndown = BurndownCalculator.new(sprint: @sprint, done_column_id: done_col_id).call
  end
end
