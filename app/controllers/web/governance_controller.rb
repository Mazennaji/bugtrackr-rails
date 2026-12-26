class Web::GovernanceController < Web::BaseController
  def delivery_pulse
    return unless current_project

    @days = params[:days].present? ? params[:days].to_i.clamp(7, 90) : 30
    @pulse = EngineeringPulseCalculator.new(project: current_project, days_window: @days).call
  end

  def okrs
    return unless current_project

    @okr_report = OkrProgressTracker.new(project: current_project).call
  end
end
