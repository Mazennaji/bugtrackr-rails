class Api::V1::SearchController < ApplicationController
  def index
    query = params[:q].to_s.strip
    if query.blank?
      return render json: { query: "", projects: [], issues: [], comments: [] }
    end

    pattern = "%#{ActiveRecord::Base.sanitize_sql_like(query)}%"
    team_ids = current_user.team_members.select(:team_id)

    projects = Project.where(team_id: team_ids)
                      .where("projects.name ILIKE :q OR projects.description ILIKE :q", q: pattern)
                      .limit(10)

    issues = Issue.joins(column: :project)
                  .includes(column: :project)
                  .where(projects: { team_id: team_ids })
                  .where("issues.title ILIKE :q OR issues.description ILIKE :q", q: pattern)
                  .limit(20)

    comments = Comment.joins(issue: { column: :project })
                      .includes(:user, issue: { column: :project })
                      .where(projects: { team_id: team_ids })
                      .where("comments.body ILIKE :q", q: pattern)
                      .limit(15)

    render json: {
      query: query,
      projects: projects.map { |p| { id: p.id, team_id: p.team_id, name: p.name, description: p.description } },
      issues: issues.map { |i| issue_result(i) },
      comments: comments.map { |c| comment_result(c) }
    }
  end

  private

  def issue_result(issue)
    project = issue.column.project
    {
      id: issue.id,
      title: issue.title,
      priority: issue.priority,
      column: issue.column.name,
      project_id: project.id,
      project_name: project.name,
      team_id: project.team_id
    }
  end

  def comment_result(comment)
    project = comment.issue.column.project
    {
      id: comment.id,
      body: comment.body,
      issue_id: comment.issue_id,
      issue_title: comment.issue.title,
      project_id: project.id,
      team_id: project.team_id,
      author: comment.user.name
    }
  end
end
