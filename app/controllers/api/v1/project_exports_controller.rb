require "csv"

class Api::V1::ProjectExportsController < ApplicationController
  before_action :set_project

  def show
    issues = @project.issues.includes(:column, :assignee, :sprint, :labels, :worklogs)

    if params[:export_format].to_s.downcase == "csv" || request.format.csv?
      send_data build_csv(issues),
                filename: "project-#{@project.id}-issues.csv",
                type: "text/csv; charset=utf-8"
    else
      render json: issues.map { |issue| export_row(issue) }
    end
  end

  private

  def set_project
    team = current_user.teams.find(params[:team_id])
    @project = team.projects.find(params[:project_id])
  end

  def export_row(issue)
    {
      id: issue.id,
      title: issue.title,
      description: issue.description,
      column: issue.column.name,
      priority: issue.priority,
      assignee: issue.assignee&.email,
      sprint: issue.sprint&.name,
      labels: issue.labels.map(&:name),
      due_date: issue.due_date&.iso8601,
      logged_minutes: issue.worklogs.sum(&:minutes),
      created_at: issue.created_at.iso8601
    }
  end

  def build_csv(issues)
    headers = %w[id title description column priority assignee sprint labels due_date logged_minutes created_at]

    CSV.generate(headers: true) do |csv|
      csv << headers
      issues.each do |issue|
        row = export_row(issue)
        csv << headers.map do |key|
          val = row[key.to_sym]
          val.is_a?(Array) ? val.join("|") : val
        end
      end
    end
  end
end
