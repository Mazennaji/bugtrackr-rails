class Api::V1::BookmarksController < ApplicationController
  def index
    bookmarks = current_user.bookmarks.includes(issue: { column: { project: :team } }).order(created_at: :desc)
    render json: bookmarks.map { |b| bookmark_json(b) }
  end

  def create
    issue = accessible_issues.find(params[:issue_id])
    bookmark = current_user.bookmarks.find_or_create_by!(issue: issue)
    render json: bookmark_json(bookmark), status: :created
  end

  def destroy
    bookmark = current_user.bookmarks.find_by!(issue_id: params[:id])
    bookmark.destroy
    render json: { message: "Bookmark removed" }
  end

  private

  def accessible_issues
    Issue.joins(column: { project: { team: :team_members } })
         .where(team_members: { user_id: current_user.id })
  end

  def bookmark_json(bookmark)
    issue = bookmark.issue
    project = issue.column.project
    {
      id: bookmark.id,
      issue_id: issue.id,
      title: issue.title,
      priority: issue.priority,
      column: issue.column.name,
      project_id: project.id,
      project_name: project.name,
      team_id: project.team_id,
      created_at: bookmark.created_at
    }
  end
end
