class Web::BoardsController < Web::BaseController
  def index
    return unless current_project

    @query = params[:q].to_s.strip
    @priority_filter = params[:priority].to_s.strip
    @label_filter = params[:label_id].to_s.strip
    @sprint_filter = params[:sprint_id].to_s.strip
    @assignee_filter = params[:assignee_id].to_s.strip
    @due_filter = params[:due].to_s.strip
    @sort_by = params[:sort].to_s.strip
    @compact_cards = session[:board_density] == "compact"
    @labels = current_project.labels.order(:name)
    @sprints = current_project.sprints.order(created_at: :desc)
    @team_users = current_team ? current_team.users.order(:name) : []
    @saved_filters = current_project.saved_filters.visible_to(current_user).order(:name)
    @columns = current_project.columns.order(:position).includes(issues: [ :assignee, :labels, :subtasks ])
  end

  def toggle_density
    session[:board_density] = session[:board_density] == "compact" ? "comfortable" : "compact"
    redirect_back fallback_location: web_board_path
  end

  def quick_setup
    team_name = "#{current_user.name}'s Team"
    team = ActiveRecord::Base.transaction do
      new_team = Team.create!(name: team_name, owner: current_user)
      TeamMember.create!(team: new_team, user: current_user, role: "owner")
      project = new_team.projects.create!(name: "Main Project", description: "Default Kanban workspace")
      [ "To Do", "In Progress", "Done" ].each_with_index do |col_name, idx|
        project.columns.create!(name: col_name, position: idx + 1)
      end
      session[:team_id] = new_team.id
      session[:project_id] = project.id
      new_team
    end

    redirect_to root_path, notice: "Workspace '#{team.name}' created with To Do, In Progress, and Done columns!"
  rescue ActiveRecord::RecordInvalid => e
    redirect_to root_path, alert: e.message
  end

  def create_team
    team = ActiveRecord::Base.transaction do
      new_team = Team.create!(name: params[:name], owner: current_user)
      TeamMember.create!(team: new_team, user: current_user, role: "owner")
      new_team
    end
    session[:team_id] = team.id
    session[:project_id] = nil
    redirect_to root_path, notice: "Team '#{team.name}' created."
  rescue ActiveRecord::RecordInvalid => e
    redirect_to root_path, alert: e.message
  end

  def create_project
    return redirect_to root_path, alert: "Create a team first." unless current_team

    project = ActiveRecord::Base.transaction do
      new_project = current_team.projects.create!(name: params[:name], description: params[:description])
      [ "To Do", "In Progress", "Done" ].each_with_index do |col_name, idx|
        new_project.columns.create!(name: col_name, position: idx + 1)
      end
      new_project
    end
    session[:project_id] = project.id
    redirect_to root_path, notice: "Project '#{project.name}' created."
  rescue ActiveRecord::RecordInvalid => e
    redirect_to root_path, alert: e.message
  end

  def create_column
    return redirect_to root_path, alert: "Create a project first." unless current_project

    position = current_project.columns.count + 1
    current_project.columns.create!(name: params[:name], position: position)
    redirect_to root_path, notice: "Column added."
  rescue ActiveRecord::RecordInvalid => e
    redirect_to root_path, alert: e.message
  end

  def update_column
    return redirect_to root_path, alert: "Select a project first." unless current_project

    column = current_project.columns.find(params[:id])
    column.update!(name: params[:name])
    redirect_to root_path, notice: "Column renamed to '#{column.name}'."
  rescue ActiveRecord::RecordInvalid => e
    redirect_to root_path, alert: e.message
  end

  def reorder_column
    return redirect_to root_path, alert: "Select a project first." unless current_project

    columns = current_project.columns.order(:position).to_a
    idx = columns.index { |c| c.id == params[:id].to_i }
    return redirect_to root_path unless idx

    target_idx = params[:direction] == "left" ? idx - 1 : idx + 1
    return redirect_to root_path if target_idx.negative? || target_idx >= columns.size

    ActiveRecord::Base.transaction do
      a = columns[idx]
      b = columns[target_idx]
      pos_a = a.position
      pos_b = b.position
      a.update!(position: pos_b)
      b.update!(position: pos_a)
    end
    redirect_to root_path, notice: "Column order updated."
  end

  def destroy_column
    return redirect_to root_path, alert: "Select a project first." unless current_project
    return redirect_to root_path, alert: "Cannot delete the last remaining column." if current_project.columns.count <= 1

    column = current_project.columns.find(params[:id])
    column.destroy
    redirect_to root_path, notice: "Column '#{column.name}' deleted."
  end

  def quick_create_issue
    return redirect_to root_path, alert: "Select a project first." unless current_project

    column = current_project.columns.find(params[:id])
    issue = column.issues.create!(title: params[:title], priority: params[:priority].presence || "medium")
    issue.record_activity!(user: current_user, action: "created", metadata: { column: column.name })
    redirect_to root_path, notice: "Quick-added Issue ##{issue.id} to #{column.name}."
  rescue ActiveRecord::RecordInvalid => e
    redirect_to root_path, alert: e.message
  end
end
