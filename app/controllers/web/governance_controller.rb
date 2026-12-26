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

  def complexity
    return unless current_project

    @complexity = ComplexityEstimator.new(project: current_project).call
  end

  def split_epic
    return redirect_to web_complexity_path, alert: "Select a project first." unless current_project

    issue = current_project.issues.find(params[:id])
    spawned = ComplexityEstimator.new(project: current_project).split_subtasks!(issue, actor: current_user)
    if spawned.any?
      redirect_to web_complexity_path, notice: "Split #{spawned.size} open subtasks from ##{issue.id} into linked child issues!"
    else
      redirect_to web_complexity_path, alert: "Issue ##{issue.id} has no unchecked subtasks to split."
    end
  end

  def handoff
    return unless current_project

    @hours = params[:hours].present? ? params[:hours].to_i.clamp(4, 72) : 16
    @handoff = ShiftHandoffBuilder.new(project: current_project, hours_window: @hours).call
  end

  def download_handoff
    return redirect_to web_handoff_path, alert: "Select a project first." unless current_project

    hours = params[:hours].present? ? params[:hours].to_i.clamp(4, 72) : 16
    pack = ShiftHandoffBuilder.new(project: current_project, hours_window: hours).call
    send_data pack[:markdown],
              filename: "#{current_project.name.parameterize.presence || 'project'}-handoff-#{hours}h.md",
              type: "text/markdown; charset=utf-8"
  end
end
