require "rails_helper"

RSpec.describe "Interactive Website Features", type: :request do
  let(:user) { User.create!(name: "Web User", email: "web-user@example.com", password: "password123") }
  let(:team) { Team.create!(name: "Web Team", owner: user) }
  let(:project) { team.projects.create!(name: "Web App") }
  let!(:todo_col) { project.columns.create!(name: "To Do", position: 1) }
  let!(:done_col) { project.columns.create!(name: "Done", position: 2) }
  let!(:issue) { todo_col.issues.create!(title: "Fix login redirect", priority: "medium") }

  before do
    team.team_members.create!(user: user, role: "owner")
    post web_login_path, params: { email: user.email, password: "password123" }
  end

  it "renders board quick filters and column quick-add links" do
    get web_board_path(due: "soon")
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Due Soon / Overdue")
    expect(response.body).to include("column_id=#{todo_col.id}")
  end

  it "supports one-click assign_me, quick_priority, batch subtasks, and export_json on issues" do
    post assign_me_web_issue_path(issue)
    expect(issue.reload.assignee_id).to eq(user.id)

    patch quick_priority_web_issue_path(issue, priority: "critical")
    expect(issue.reload.priority).to eq("critical")

    issue.subtasks.create!(title: "Step 1", completed: false)
    post complete_all_subtasks_web_issue_path(issue)
    expect(issue.subtasks.where(completed: false).count).to eq(0)

    delete clear_completed_subtasks_web_issue_path(issue)
    expect(issue.subtasks.count).to eq(0)

    get export_json_web_issue_path(issue)
    expect(response).to have_http_status(:ok)
    expect(response.content_type).to include("application/json")
  end

  it "exports global search results as CSV" do
    get web_export_search_csv_path(q: "login")
    expect(response).to have_http_status(:ok)
    expect(response.content_type).to include("text/csv")
    expect(response.body).to include("Fix login redirect")
  end

  it "supports quick_due, advance_stage, bookmark filtering/export, and notification delete" do
    patch quick_due_web_issue_path(issue, preset: "today")
    expect(issue.reload.due_date).not_to be_nil

    patch advance_stage_web_issue_path(issue, direction: "next")
    expect(issue.reload.column_id).to eq(done_col.id)

    bm = user.bookmarks.create!(issue: issue)
    get web_bookmarks_path(q: "login")
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Fix login redirect")

    get web_export_bookmarks_md_path
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Bookmarked Issues")

    delete web_destroy_bookmark_path(bm)
    expect(user.bookmarks.count).to eq(0)

    notif = user.notifications.create!(notifiable: issue)
    delete web_destroy_notification_path(notif)
    expect(user.notifications.count).to eq(0)
  end
end
