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

  it "supports my_tasks export/complete, label purge, sprint status filter/delete, and template clone/export" do
    issue.update!(assignee: user)
    get web_export_my_tasks_md_path
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Fix login redirect")

    post web_complete_my_task_path(issue)
    expect(issue.reload.column_id).to eq(done_col.id)

    project.labels.create!(name: "UnusedTag", color: "#ef4444")
    delete web_purge_unused_labels_path
    expect(project.labels.where(name: "UnusedTag")).to be_empty

    sprint = project.sprints.create!(name: "Planned S", status: "planned")
    get web_sprints_path(status: "planned")
    expect(response.body).to include("Planned S")
    delete web_destroy_sprint_path(sprint)
    expect(project.sprints.count).to eq(0)

    tpl = project.issue_templates.create!(name: "Bug", title_prefix: "[BUG] ", default_priority: "high")
    post web_clone_template_path(tpl)
    expect(project.issue_templates.where(name: "Bug (Copy)")).to exist

    get web_export_templates_json_path
    expect(response).to have_http_status(:ok)
    expect(response.content_type).to include("application/json")
  end

  it "supports issues_list CSV export, team filter/CSV/revoke, webhook rotate/pause/resume, and settings column add" do
    get web_export_issues_list_csv_path(unassigned: "1")
    expect(response).to have_http_status(:ok)
    expect(response.content_type).to include("text/csv")

    get web_export_team_csv_path
    expect(response).to have_http_status(:ok)
    expect(response.body).to include(user.email)

    inv = team.team_invitations.create!(email: "newdev@example.com", role: "developer", invited_by: user)
    delete web_destroy_invitation_path(inv)
    expect(team.team_invitations.count).to eq(0)

    hook = project.webhooks.create!(url: "https://hooks.example.com/test", events: [ "issue.created" ])
    old_secret = hook.secret
    post web_rotate_webhook_secret_path(hook)
    expect(hook.reload.secret).not_to eq(old_secret)

    post web_pause_all_webhooks_path
    expect(hook.reload.active).to be(false)

    post web_resume_all_webhooks_path
    expect(hook.reload.active).to be(true)

    post web_create_settings_column_path, params: { name: "QA Review" }
    expect(project.columns.where(name: "QA Review")).to exist
  end
end
