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

  it "supports sprint detail edit/export, time reports filter/export, triage assign/filter, and watchlist filter/export" do
    sprint = project.sprints.create!(name: "S1", status: "active")
    patch web_update_sprint_detail_path(sprint), params: { name: "S1 Updated", goal: "Ship fast" }
    expect(sprint.reload.name).to eq("S1 Updated")

    get web_export_sprint_md_path(sprint)
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("S1 Updated")

    issue.worklogs.create!(user: user, minutes: 45, note: "Debugging")
    get web_time_reports_path(days: "7", user_id: user.id)
    expect(response).to have_http_status(:ok)

    get web_export_timesheet_md_path
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Time Report")

    get web_triage_path(priority: "medium")
    expect(response).to have_http_status(:ok)
    patch web_claim_issue_path(issue), params: { assignee_id: user.id, priority: "high" }
    expect(issue.reload.assignee_id).to eq(user.id)

    issue.issue_watchers.create!(user: user)
    get web_watchlist_path(q: "login")
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Fix login redirect")

    get web_export_watchlist_md_path
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Watched Issues")
  end

  it "supports dashboard quick issue, upgraded heatmap, and forgot/reset password flow" do
    post web_dashboard_quick_issue_path, params: { title: "Quick dash bug", priority: "high", column_id: todo_col.id }
    expect(project.issues.where(title: "Quick dash bug", assignee_id: user.id)).to exist

    get web_heatmap_path(weeks: 26)
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("26-Week Contribution Graph")

    delete web_logout_path
    get web_forgot_password_path
    expect(response).to have_http_status(:ok)

    post web_forgot_password_path, params: { email: user.email }
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Open Password Reset")

    token = user.generate_token_for(:password_reset)
    get web_reset_password_path(token: token)
    expect(response).to have_http_status(:ok)

    patch web_reset_password_path, params: { token: token, password: "newpassword123", password_confirmation: "newpassword123" }
    expect(response).to redirect_to(web_login_path)
    expect(user.reload.authenticate("newpassword123")).to be_truthy
  end

  it "supports heatmap CSV, activity search/CSV, deadlines filter, saved_filter clone, mark_done, completed md, and status.json" do
    get web_export_heatmap_csv_path(weeks: 12)
    expect(response).to have_http_status(:ok)
    expect(response.content_type).to include("text/csv")

    get web_activity_path(q: "login")
    expect(response).to have_http_status(:ok)

    get web_export_activity_csv_path
    expect(response).to have_http_status(:ok)
    expect(response.content_type).to include("text/csv")

    get web_deadlines_path(bucket: "overdue")
    expect(response).to have_http_status(:ok)

    sf = project.saved_filters.create!(user: user, name: "High Bugs", query_params: { priority: "high" })
    post web_clone_saved_filter_path(sf)
    expect(project.saved_filters.where(name: "High Bugs (Copy)")).to exist

    post mark_done_web_issue_path(issue)
    expect(issue.reload.column_id).to eq(done_col.id)

    get web_completed_export_md_path
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Completed Archive")

    get "#{web_status_path}.json"
    expect(response).to have_http_status(:ok)
    expect(response.content_type).to include("application/json")
  end

  it "supports profile worklogs CSV, profile API token, focus switcher & note, docs method filter & postman export, and changelog search" do
    issue.worklogs.create!(user: user, minutes: 30, note: "Spec work")
    get web_profile_worklogs_csv_path
    expect(response).to have_http_status(:ok)
    expect(response.content_type).to include("text/csv")

    post web_profile_api_token_path
    expect(response).to have_http_status(:found)

    get web_focus_path(issue_id: issue.id)
    expect(response).to have_http_status(:ok)

    post web_focus_note_path(issue), params: { body: "Making steady progress" }
    expect(issue.comments.where(body: "Making steady progress")).to exist

    get web_docs_path(http_method: "GET")
    expect(response).to have_http_status(:ok)

    get web_docs_postman_path
    expect(response).to have_http_status(:ok)
    expect(response.content_type).to include("application/json")

    get web_changelog_path(q: "Heatmap")
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("v2.6")
  end

  it "supports help search, directory filter/CSV, mentions filter/MD, velocity filter/CSV, and status_report MD" do
    get web_help_path(q: "Pomodoro")
    expect(response).to have_http_status(:ok)

    get web_directory_path(q: user.name)
    expect(response).to have_http_status(:ok)
    expect(response.body).to include(user.email)

    get web_export_directory_csv_path
    expect(response).to have_http_status(:ok)
    expect(response.content_type).to include("text/csv")

    get web_mentions_path(scope: "mentions_only")
    expect(response).to have_http_status(:ok)

    get web_export_mentions_md_path
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Mentions & Discussions")

    get web_velocity_path(status: "completed")
    expect(response).to have_http_status(:ok)

    get web_export_velocity_csv_path
    expect(response).to have_http_status(:ok)
    expect(response.content_type).to include("text/csv")

    get web_export_status_report_md_path
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Status Report")
  end

  it "supports tech tools: api health, webhook signature verifier, git helper on issue, schema inspector, security audit, and queue inspector" do
    get "/api/v1/health"
    expect(response).to have_http_status(:ok)
    expect(response.parsed_body["status"]).to eq("ok")

    get web_issue_path(issue)
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Git Branch &amp; Commit Helper")

    get web_webhooks_path(sig_secret: "abc", sig_payload: '{"ok":true}')
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("X-BugTrackr-Signature")

    get web_schema_inspector_path
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Database &amp; Schema Inspector")

    get web_security_audit_path
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Security Posture Audit")

    get web_queue_inspector_path
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Background Queue Inspector")
  end

  it "supports api echo, webhook simulator, routes explorer, runtime info, integrity check, and headers inspector" do
    token = JsonWebToken.encode({ user_id: user.id }, 1.hour.from_now)
    post "/api/v1/debug/echo", params: { ping: "pong" }, headers: { "Authorization" => "Bearer #{token}" }
    expect(response).to have_http_status(:ok)
    expect(response.parsed_body["echo"]["ping"]).to eq("pong")

    hook = project.webhooks.create!(url: "https://hooks.example.com/sim", events: [ "issue.created" ])
    get web_webhooks_path(sim_hook_id: hook.id, sim_event: "issue.created")
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Simulated Delivery Preview")

    get web_routes_explorer_path(q: "health")
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("/api/v1/health")

    get web_runtime_info_path
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Runtime &amp; Environment Diagnostics")

    get web_integrity_check_path
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Data Integrity &amp; Orphan Checker")

    get web_headers_inspector_path
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Security Headers &amp; Filter Inspector")
  end

  it "supports api metrics, cache inspector, storage inspector, jwt decoder, dependency dot export, and tech dossier" do
    get "/api/v1/metrics"
    expect(response).to have_http_status(:ok)
    expect(response.parsed_body).to have_key("issues_total")

    get web_cache_inspector_path
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Cache &amp; Session Inspector")

    get web_storage_inspector_path
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("ActiveStorage Usage Inspector")

    token = JsonWebToken.encode({ user_id: user.id }, 1.hour.from_now)
    get web_jwt_inspector_path(token: token)
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Valid JWT")

    get web_export_dependency_dot_path
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("digraph BugTrackrDependencies")

    get web_tech_dossier_path
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Technical &amp; Ops Dossier")
  end

  it "supports db benchmark, crypto check, env checklist, openapi summary, prometheus metrics, sitemap, and security.txt" do
    get web_db_benchmark_path
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Database Query Benchmark")

    get web_crypto_check_path
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Crypto &amp; Token Diagnostics")

    get web_env_checklist_path
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Environment Readiness Checklist")

    get web_openapi_summary_path
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("OpenAPI Spec Summary")

    get "/api/v1/metrics.prom"
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("bugtrackr_issues_total")

    get "/sitemap.xml"
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("<urlset")

    get "/.well-known/security.txt"
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Contact: mailto:security@bugtrackr.local")
  end

  it "supports webhook playground, sla breach scan, db table stats, json validator, password audit, robots.txt, and openapi.json" do
    get web_webhook_playground_path(payload: '{"ok":true}', secret: "abc")
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Webhook Signature Playground")

    get web_sla_breach_scan_path
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("SLA Breach Scanner")

    get web_db_table_stats_path
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Database Table Statistics")

    get web_json_validator_path(raw_json: '{"hello":"world"}')
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Valid JSON")

    get web_password_audit_path(candidate: "StrongPass#2026!")
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Password Entropy Estimator")

    get "/robots.txt"
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Sitemap:")

    get "/api/v1/openapi.json"
    expect(response).to have_http_status(:ok)
    expect(response.parsed_body).to have_key("paths")
  end

  it "supports regex tester, encoding tool, id generator, db index audit, cron helper, humans.txt, and api ping" do
    get web_regex_tester_path(pattern: "BUG-\\d+", text: "BUG-42")
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Regex Pattern Tester")

    get web_encoding_tool_path(input: "hello")
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("aGVsbG8=")

    get web_id_generator_path
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("btk_live_")

    get web_db_index_audit_path
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Database Index &amp; Foreign Key Auditor")

    get web_cron_helper_path(expression: "0 9 * * 1")
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Cron Schedule Explainer")

    get "/humans.txt"
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Project: BugTrackr")

    get "/api/v1/ping"
    expect(response).to have_http_status(:ok)
    expect(response.parsed_body["pong"]).to be(true)
  end

  it "supports hash tool, http codes, epoch tool, url inspector, contrast check, manifest.webmanifest, and api version" do
    get web_hash_tool_path(input: "bugtrackr")
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Hash &amp; Checksum Generator")

    get web_http_codes_path(q: "422")
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Unprocessable Content")

    get web_epoch_tool_path(input: "1700000000")
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("2023-11-14")

    get web_url_inspector_path(url: "https://example.com/issues?page=2")
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("example.com")

    get web_contrast_check_path(fg: "#ffffff", bg: "#0f172a")
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Color Contrast &amp; WCAG Checker")

    get "/manifest.webmanifest"
    expect(response).to have_http_status(:ok)
    expect(JSON.parse(response.body)["name"]).to eq("BugTrackr")

    get "/api/v1/version"
    expect(response).to have_http_status(:ok)
    expect(response.parsed_body["api_version"]).to eq("v1")
  end

  it "supports subnet calc, csv json tool, diff tool, mime lookup, slug tool, well-known health, and api ready" do
    get web_subnet_calc_path(cidr: "192.168.1.0/24")
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("192.168.1.255")

    get web_csv_json_tool_path(csv: "a,b\n1,2")
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("CSV to JSON Converter")

    get web_diff_tool_path(left: "x", right: "y")
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Text &amp; Payload Diff Checker")

    get web_mime_lookup_path(q: "json")
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("application/json")

    get web_slug_tool_path(text: "Add API Ready")
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("feat/add-api-ready")

    get "/.well-known/health"
    expect(response).to have_http_status(:ok)
    expect(response.parsed_body["status"]).to eq("ok")

    get "/api/v1/ready"
    expect(response).to have_http_status(:ok)
    expect(response.parsed_body["ready"]).to be(true)
  end

  it "supports query explain, markdown preview, yaml json tool, email lint, semver tool, change-password redirect, and api stats" do
    get web_query_explain_path(preset: "issues_by_priority")
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("SQL EXPLAIN Query Plan Inspector")

    get web_markdown_preview_path(md: "# Hello")
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Markdown to HTML Previewer")

    get web_yaml_json_tool_path(yaml: "name: BugTrackr")
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("BugTrackr")

    get web_email_lint_path(email: "dev@example.com")
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Valid Format")

    get web_semver_tool_path(version: "2.1.0")
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("2.1.1")

    get "/.well-known/change-password"
    expect(response).to redirect_to(web_forgot_password_path)

    get "/api/v1/stats"
    expect(response).to have_http_status(:ok)
    expect(response.parsed_body).to have_key("issues_by_priority")
  end

  it "supports cors headers, jwt builder, json yaml tool, char inspector, schema ddl, ads.txt, and api uptime" do
    get web_cors_headers_path(origin: "https://tracker.example.com")
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("https://tracker.example.com")

    get web_jwt_builder_path(ttl: 30)
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Authorization: Bearer ")

    get web_json_yaml_tool_path(json: '{"a":1}')
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("JSON to YAML Converter")

    get web_char_inspector_path(text: "Hi")
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("U+0048")

    get web_schema_ddl_path
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("CREATE TABLE issues")

    get "/ads.txt"
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("No third-party ad networks authorized")

    get "/api/v1/uptime"
    expect(response).to have_http_status(:ok)
    expect(response.parsed_body["status"]).to eq("up")
  end

  it "supports rate calc, migrations view, json flatten, key fingerprint, xml validator, healthz, and api limits" do
    get web_rate_calc_path(requests: 300, window: 60)
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("5.0 req/s")

    get web_migrations_view_path
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Database Migration History")

    get web_json_flatten_path(raw_json: '{"a":{"b":2}}')
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("a.b")

    get web_key_fingerprint_path(material: "secret-key")
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("SHA256:")

    get web_xml_validator_path(xml: "<ok/>")
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Valid XML")

    get "/healthz"
    expect(response).to have_http_status(:ok)
    expect(response.parsed_body["ok"]).to be(true)

    get "/api/v1/limits"
    expect(response).to have_http_status(:ok)
    expect(response.parsed_body["api_version"]).to eq("v1")
  end

  it "supports basic auth tool, pool inspector, md table tool, color converter, jwt claims, livez, and api schema" do
    get web_basic_auth_tool_path(username: "u", password: "p")
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Authorization: Basic ")

    get web_pool_inspector_path
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Database Connection Pool Inspector")

    get web_md_table_tool_path(csv: "A,B\n1,2")
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("| A | B |")

    get web_color_converter_path(hex: "#ef4444")
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("rgb(239, 68, 68)")

    get web_jwt_claims_path(sub: "user:5", ttl: 15)
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("user:5")

    get "/livez"
    expect(response).to have_http_status(:ok)
    expect(response.parsed_body["live"]).to be(true)

    get "/api/v1/schema"
    expect(response).to have_http_status(:ok)
    expect(response.parsed_body["tables"]).to include("issues")
  end

  it "supports query builder, env redactor, json dedupe, ip classifier, log analyzer, readyz, and api counts" do
    get web_query_builder_path(base_url: "https://api.example.com", pairs: "a=1")
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("https://api.example.com?a=1")

    get web_env_redactor_path(env_text: "API_KEY=secret123")
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("API_KEY=[REDACTED]")

    get web_json_dedupe_path(raw_json: '["x","x","y"]')
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("2 Unique")

    get web_ip_classifier_path(ip: "127.0.0.1")
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("IPv4")

    get web_log_analyzer_path(logs: "ERROR boom")
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Log Severity Analyzer")

    get "/readyz"
    expect(response).to have_http_status(:ok)
    expect(response.parsed_body["ready"]).to be(true)

    get "/api/v1/counts"
    expect(response).to have_http_status(:ok)
    expect(response.parsed_body).to have_key("issues")
  end

  it "supports curl builder, column defaults, json canonical, text metrics, dsn parser, status.txt, and echo headers" do
    get web_curl_builder_path(http_method: "GET", url: "https://api.example.com/v1")
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("curl -X GET")

    get web_column_defaults_path(table: "issues")
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Table Column &amp; Default Inspector")

    get web_json_canonical_path(raw_json: '{"b":1,"a":2}')
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Canonicalized")

    get web_text_metrics_path(text: "one two three")
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("3 Words")

    get web_dsn_parser_path(dsn: "postgres://u:p@localhost:5432/db")
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("[REDACTED]")

    get "/status.txt"
    expect(response).to have_http_status(:ok)
    expect(response.body).to start_with("OK ")

    get "/api/v1/echo_headers"
    expect(response).to have_http_status(:ok)
    expect(response.parsed_body["method"]).to eq("GET")
  end

  it "supports ua inspector, index list, json csv tool, uuid inspector, md outline, ping.txt, and api endpoints" do
    get web_ua_inspector_path(ua: "curl/8.0")
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("cURL")

    get web_index_list_path
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Database Index Catalog")

    get web_json_csv_tool_path(raw_json: '[{"a":1}]')
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("JSON to CSV Converter")

    get web_uuid_inspector_path(uuid: "550e8400-e29b-41d4-a716-446655440000")
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("RFC 4122")

    get web_md_outline_path(md: "# Top\n[Link](/docs)")
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("1 Headings")

    get "/ping.txt"
    expect(response).to have_http_status(:ok)
    expect(response.body).to eq("pong\n")

    get "/api/v1/endpoints"
    expect(response).to have_http_status(:ok)
    expect(response.parsed_body["endpoints"]).to include("/api/v1/health")
  end

  it "supports cache header tool, fk map, json schema infer, bitwise tool, sla hours tool, time.json, and api diagnostics" do
    get web_cache_header_tool_path(visibility: "private", max_age: 60, swr: 0)
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Cache-Control: private, max-age=60")

    get web_fk_map_path
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Database Foreign Key Map")

    get web_json_schema_infer_path(raw_json: '{"ok":true}')
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("JSON Schema Type Inferrer")

    get web_bitwise_tool_path(input: "0x10")
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("0b10000")

    get web_sla_hours_tool_path(hours: 24)
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("3 Business Days")

    get "/time.json"
    expect(response).to have_http_status(:ok)
    expect(response.parsed_body).to have_key("epoch")

    get "/api/v1/diagnostics"
    expect(response).to have_http_status(:ok)
    expect(response.parsed_body["database_connected"]).to be(true)
  end

  it "supports endpoint bench, csv profiler, json diff tool, token policy gen, duration calc, version.json, and api summary" do
    get web_endpoint_bench_path
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Subsystem Latency Benchmarker")

    get web_csv_profiler_path(csv: "col1,col2\na,1\nb,2")
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("CSV Column Profiler")

    get web_json_diff_tool_path(left: '{"x":1}', right: '{"x":2}')
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("JSON Object Diff Calculator")

    get web_token_policy_gen_path(length: 16, mode: "hex")
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Policy Token Generator")

    get web_duration_calc_path(start_at: "2026-12-30T10:00:00Z", end_at: "2026-12-30T11:00:00Z")
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("1.0 hrs")

    get "/version.json"
    expect(response).to have_http_status(:ok)
    expect(response.parsed_body["app"]).to eq("BugTrackr")

    get "/api/v1/summary"
    expect(response).to have_http_status(:ok)
    expect(response.parsed_body).to have_key("issues_total")
  end

  it "supports backoff sim, table snapshot, json pluck, data uri tool, sql in tool, info.json, and api priorities" do
    get web_backoff_sim_path(base: 2, attempts: 3, max: 10)
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Webhook Retry Backoff Simulator")

    get web_table_snapshot_path
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Database Row-Count Snapshot")

    get web_json_pluck_path(raw_json: '[{"name":"ok"}]', key: "name")
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("1 Values")

    get web_data_uri_tool_path(mime: "text/plain", content: "hi")
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("data:text/plain;base64,aGk=")

    get web_sql_in_tool_path(items: "1,2")
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("IN (1, 2)")

    get "/info.json"
    expect(response).to have_http_status(:ok)
    expect(response.parsed_body["name"]).to eq("BugTrackr")

    get "/api/v1/priorities"
    expect(response).to have_http_status(:ok)
    expect(response.parsed_body).to have_key("critical")
  end

  it "supports hmac tool, pk inspector, json null audit, regex escape, calendar calc, heartbeat.json, and api activity stats" do
    get web_hmac_tool_path(secret: "k", message: "m")
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("HMAC Multi-Algorithm Signer")

    get web_pk_inspector_path
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Primary Key Inspector")

    get web_json_null_audit_path(raw_json: '{"a":null}')
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("1 Nulls")

    get web_regex_escape_path(input: "a.b")
    expect(response).to have_http_status(:ok)
    expect(response.body).to include('a\.b')

    get web_calendar_calc_path(date: "2026-12-30")
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Q4")

    get "/heartbeat.json"
    expect(response).to have_http_status(:ok)
    expect(response.parsed_body["alive"]).to be(true)

    get "/api/v1/activity_stats"
    expect(response).to have_http_status(:ok)
    expect(response.parsed_body).to have_key("activities_total")
  end

  it "supports link header tool, type dist, json groupby, slug batch tool, color shades, ok.txt, and api storage stats" do
    get web_link_header_tool_path(base_url: "https://api.example.com/items", page: 2, total: 4)
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Pagination Link Header Builder")

    get web_type_dist_path
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Column Type Distribution")

    get web_json_groupby_path(raw_json: '[{"s":"ok"}]', key: "s")
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("JSON Array Group-By Counter")

    get web_slug_batch_tool_path(lines: "One\nOne")
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("one-2")

    get web_color_shades_path(hex: "#ef4444")
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Color Shade &amp; Tint Generator")

    get "/ok.txt"
    expect(response).to have_http_status(:ok)
    expect(response.body).to eq("ok\n")

    get "/api/v1/storage_stats"
    expect(response).to have_http_status(:ok)
    expect(response.parsed_body).to have_key("blobs_count")
  end

  it "supports csp builder, nullable audit, json minify, path splitter, ms diff tool, ready.json, and api team counts" do
    get web_csp_builder_path(default_src: "'self'")
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Content-Security-Policy:")

    get web_nullable_audit_path
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Nullable Columns Auditor")

    get web_json_minify_path(raw_json: '{ "a": 1 }')
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("{&quot;a&quot;:1}")

    get web_path_splitter_path(path: "/api/v1/health")
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Depth 3")

    get web_ms_diff_tool_path(start_ms: 1000, end_ms: 2500)
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("1500 ms")

    get "/ready.json"
    expect(response).to have_http_status(:ok)
    expect(response.parsed_body["ready"]).to be(true)

    get "/api/v1/team_counts"
    expect(response).to have_http_status(:ok)
    expect(response.parsed_body).to have_key("teams_total")
  end

  it "supports hsts builder, timestamp audit, json sort tool, domain parser, uuid batch tool, alive.json, and api webhook stats" do
    get web_hsts_builder_path(max_age: 3600, subdomains: "1", preload: "1")
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Strict-Transport-Security:")

    get web_timestamp_audit_path
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Timestamp Columns Auditor")

    get web_json_sort_tool_path(raw_json: '["b","a"]')
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("2 Items")

    get web_domain_parser_path(url: "https://sub.example.org/docs")
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("example.org")

    get web_uuid_batch_tool_path(prefix: "bug", count: 3)
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("bug_")

    get "/alive.json"
    expect(response).to have_http_status(:ok)
    expect(response.parsed_body["alive"]).to be(true)

    get "/api/v1/webhook_stats"
    expect(response).to have_http_status(:ok)
    expect(response.parsed_body).to have_key("webhooks_total")
  end

  it "supports referrer policy builder, table naming audit, json remap, md stats, month bounds, status/up.json, and api worklog stats" do
    get "/referrer_policy_tool", params: { policy: "no-referrer", camera: "1" }
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Referrer-Policy: no-referrer")

    get "/table_naming_audit"
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Table Naming Auditor")

    get "/json_remap", params: { raw_json: '{"a": 1}', from_key: "a", to_key: "b" }
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("&quot;b&quot;: 1")

    get "/md_stats", params: { markdown: "# Hello\n- Item" }
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Markdown Stats Analyzer")

    get "/month_bounds", params: { month: "2027-01" }
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("2027-01-31")

    get "/status/up.json"
    expect(response).to have_http_status(:ok)
    expect(response.parsed_body["up"]).to be(true)

    get "/api/v1/worklog_stats"
    expect(response).to have_http_status(:ok)
    expect(response.parsed_body).to have_key("worklogs_total")
  end

  it "supports csp header builder, foreign key audit, json depth, slugify batch, quarter bounds, status/ready.json, and api comment stats" do
    get "/csp_header_tool", params: { default_src: "https:" }
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("default-src https:")

    get "/foreign_key_audit"
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Foreign Key Auditor")

    get "/json_depth_tool", params: { raw_json: '{"a": [1, 2]}' }
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Depth 3")

    get "/slugify_batch", params: { lines_text: "Hello World" }
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("hello-world")

    get "/quarter_bounds", params: { quarter: "2027-Q1" }
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("2027-03-31")

    get "/status/ready.json"
    expect(response).to have_http_status(:ok)
    expect(response.parsed_body["ready"]).to be(true)

    get "/api/v1/comment_stats"
    expect(response).to have_http_status(:ok)
    expect(response.parsed_body).to have_key("comments_total")
  end

  it "supports cors header builder, primary key audit, yaml validator, base64 codec, week number, status/health.json, and api attachment stats" do
    get "/cors_header_tool", params: { origin: "https://client.dev" }
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Access-Control-Allow-Origin: https://client.dev")

    get "/primary_key_audit"
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Primary Key Auditor")

    get "/yaml_validator", params: { raw_yaml: "name: bugtrackr" }
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Valid YAML")

    get "/base64_tool", params: { text: "bugtrackr", mode: "encode" }
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("YnVndHJhY2ty")

    get "/week_number_tool", params: { date: "2027-01-02" }
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("2026-W53")

    get "/status/health.json"
    expect(response).to have_http_status(:ok)
    expect(response.parsed_body["healthy"]).to be(true)

    get "/api/v1/attachment_stats"
    expect(response).to have_http_status(:ok)
    expect(response.parsed_body).to have_key("blobs_total")
  end

  it "supports cache control builder, nullability audit, hex color, word frequency, leap year, status/ping.json, and api subtask stats" do
    get "/cache_control_tool", params: { mode: "private", max_age: "120" }
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Cache-Control: private, max-age=120")

    get "/nullability_audit"
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Column Nullability Auditor")

    get "/hex_color_tool", params: { hex: "#3b82f6" }
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("rgb(59, 130, 246)")

    get "/word_frequency_tool", params: { text: "bug bug fix" }
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("3 words")

    get "/leap_year_tool", params: { year: "2028" }
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("366 days")

    get "/status/ping.json"
    expect(response).to have_http_status(:ok)
    expect(response.parsed_body["pong"]).to be(true)

    get "/api/v1/subtask_stats"
    expect(response).to have_http_status(:ok)
    expect(response.parsed_body).to have_key("subtasks_total")
  end

  it "supports nosniff header tool, index coverage audit, query string parser, line ending normalizer, epoch duration, status/info.json, and api sprint stats" do
    get "/nosniff_header_tool", params: { frame_option: "SAMEORIGIN" }
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("X-Frame-Options: SAMEORIGIN")

    get "/index_coverage_audit"
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Index Coverage Auditor")

    get "/query_string_tool", params: { raw_query: "?b=2&a=1" }
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("a=1&amp;b=2")

    get "/line_ending_tool", params: { text: "a\nb", target: "crlf" }
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("CRLF")

    get "/epoch_duration_tool", params: { seconds: "3661" }
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("1h 1m 1s")

    get "/status/info.json"
    expect(response).to have_http_status(:ok)
    expect(response.parsed_body["status"]).to eq("ok")

    get "/api/v1/sprint_stats"
    expect(response).to have_http_status(:ok)
    expect(response.parsed_body).to have_key("sprints_total")
  end

  it "supports robots.txt generator, schema version audit, csv header inspector, text case converter, timezone offset, status/version.json, and api label stats" do
    get "/robots_txt_tool", params: { user_agent: "Googlebot" }
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("User-agent: Googlebot")

    get "/schema_version_audit"
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Schema Version Checker")

    get "/csv_header_tool", params: { csv_text: "a,b\n1,2" }
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("2 columns")

    get "/text_case_tool", params: { text: "BugTrackr API" }
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("bug_trackr_api")

    get "/timezone_offset_tool", params: { zone: "UTC" }
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("+00:00")

    get "/status/version.json"
    expect(response).to have_http_status(:ok)
    expect(response.parsed_body["api_version"]).to eq("v1")

    get "/api/v1/label_stats"
    expect(response).to have_http_status(:ok)
    expect(response.parsed_body).to have_key("labels_total")
  end

  it "supports sitemap xml, table row estimator, regex tester, hash digest, cidr range, status/metrics.json, and api watcher stats" do
    get "/sitemap_xml_tool", params: { urls_text: "https://bugtrackr.dev/" }
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Sitemap XML Generator")

    get "/table_row_audit"
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Table Row Estimator")

    get "/regex_tester_tool", params: { pattern: 'issue-(\d+)', text: "fix/issue-99" }
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("issue-99")

    get "/hash_digest_tool", params: { text: "bugtrackr" }
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Hash Digest Generator")

    get "/cidr_range_tool", params: { cidr: "10.0.0.0/24" }
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("256 IPs")

    get "/status/metrics.json"
    expect(response).to have_http_status(:ok)
    expect(response.parsed_body).to have_key("services_count")

    get "/api/v1/watcher_stats"
    expect(response).to have_http_status(:ok)
    expect(response.parsed_body).to have_key("watchers_total")
  end

  it "supports tls header tool, column type audit, uuid v4 tool, json pretty tool, semver compare, status/build.json, and api activity counts" do
    get "/tls_header_tool", params: { max_age: "3600", cross_domain: "none" }
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Strict-Transport-Security: max-age=3600")

    get "/column_type_audit"
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Column Type Auditor")

    get "/uuid_v4_tool", params: { count: "2" }
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("2 UUIDs")

    get "/json_pretty_tool", params: { raw_json: '{"k":1}', indent: "4" }
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("4-space")

    get "/semver_compare_tool", params: { version_a: "2.1.0", version_b: "2.0.0" }
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("newer than")

    get "/status/build.json"
    expect(response).to have_http_status(:ok)
    expect(response.parsed_body).to have_key("services_count")

    get "/api/v1/activity_counts"
    expect(response).to have_http_status(:ok)
    expect(response.parsed_body).to have_key("activities_total")
  end
end
