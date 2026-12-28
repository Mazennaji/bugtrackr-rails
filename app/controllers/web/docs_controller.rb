class Web::DocsController < Web::BaseController
  layout "landing"

  skip_before_action :require_login!, :load_sidebar_context

  ENDPOINT_GROUPS = [
    {
      id: "auth",
      title: "Authentication & Profile",
      description: "Register users, exchange credentials for JWT tokens, refresh sessions, and manage profile details.",
      endpoints: [
        { method: "POST", path: "/api/v1/auth/register", summary: "Create a new user account and receive a JWT access token.", auth: false, body: '{"name": "Jane Doe", "email": "jane@example.com", "password": "secret123"}' },
        { method: "POST", path: "/api/v1/auth/login", summary: "Authenticate with email and password to obtain JWT + refresh token.", auth: false, body: '{"email": "jane@example.com", "password": "secret123"}' },
        { method: "POST", path: "/api/v1/auth/refresh", summary: "Exchange a valid refresh token for a new access token.", auth: false, body: '{"refresh_token": "<token>"}' },
        { method: "GET", path: "/api/v1/profile", summary: "Fetch the currently authenticated user profile.", auth: true },
        { method: "PATCH", path: "/api/v1/profile", summary: "Update name or email for the current user.", auth: true, body: '{"name": "Jane Smith"}' },
        { method: "PATCH", path: "/api/v1/profile/password", summary: "Change the current user password.", auth: true, body: '{"current_password": "old", "password": "newpassword"}' }
      ]
    },
    {
      id: "teams",
      title: "Teams, Members & Invitations",
      description: "Manage multi-tenant teams, RBAC roles (owner, admin, member, viewer), and shareable invite tokens.",
      endpoints: [
        { method: "GET", path: "/api/v1/teams", summary: "List all teams the current user belongs to.", auth: true },
        { method: "POST", path: "/api/v1/teams", summary: "Create a new team with an auto-generated unique slug.", auth: true, body: '{"name": "Core Engineering"}' },
        { method: "GET", path: "/api/v1/teams/:team_id/team_members", summary: "List members and their roles in a team.", auth: true },
        { method: "POST", path: "/api/v1/teams/:team_id/invitations", summary: "Create an invitation link for a teammate.", auth: true, body: '{"email": "dev@example.com", "role": "member"}' },
        { method: "POST", path: "/api/v1/invitations/:token/accept", summary: "Accept a pending team invitation token.", auth: true }
      ]
    },
    {
      id: "projects",
      title: "Projects, Columns, Analytics & Exports",
      description: "Organize projects inside teams, manage Kanban columns, inspect metrics, and export data.",
      endpoints: [
        { method: "GET", path: "/api/v1/teams/:team_id/projects", summary: "List all projects in a team.", auth: true },
        { method: "POST", path: "/api/v1/teams/:team_id/projects", summary: "Create a project (auto-creates To Do, In Progress, Done columns).", auth: true, body: '{"name": "Mobile App", "description": "iOS and Android"}' },
        { method: "GET", path: "/api/v1/teams/:team_id/projects/:id/board", summary: "Return the full Kanban board with columns and nested issues.", auth: true },
        { method: "GET", path: "/api/v1/teams/:team_id/projects/:project_id/analytics", summary: "Fetch issue totals by column, priority, overdue count, and sprint velocity.", auth: true },
        { method: "GET", path: "/api/v1/teams/:team_id/projects/:project_id/export", summary: "Export project issues as CSV or JSON (?format=csv|json).", auth: true },
        { method: "POST", path: "/api/v1/teams/:team_id/projects/:project_id/columns", summary: "Add a new column to a project board.", auth: true, body: '{"name": "In Review", "position": 3}' }
      ]
    },
    {
      id: "issues",
      title: "Issues, Bulk Actions & Cloning",
      description: "Create, filter, move, clone, and bulk-update issues inside any project.",
      endpoints: [
        { method: "GET", path: "/api/v1/teams/:team_id/projects/:project_id/issues", summary: "List issues with optional filters (priority, sprint_id, q).", auth: true },
        { method: "POST", path: "/api/v1/teams/:team_id/projects/:project_id/issues", summary: "Create a new issue in a column.", auth: true, body: '{"title": "Fix login timeout", "priority": "high", "column_id": 1}' },
        { method: "PATCH", path: "/api/v1/teams/:team_id/projects/:project_id/issues/:id/move", summary: "Move an issue to a different column and record activity.", auth: true, body: '{"column_id": 2}' },
        { method: "POST", path: "/api/v1/teams/:team_id/projects/:project_id/issues/:id/clone", summary: "Duplicate an issue along with its labels and subtasks.", auth: true },
        { method: "POST", path: "/api/v1/teams/:team_id/projects/:project_id/issues/bulk", summary: "Bulk move, reprioritize, assign sprint, or delete multiple issues.", auth: true, body: '{"issue_ids": [1, 2], "action": "priority", "priority": "critical"}' }
      ]
    },
    {
      id: "collaboration",
      title: "Comments, Subtasks, Attachments & Dependencies",
      description: "Collaborate with threaded comments, @mentions, emoji reactions, checklists, files, and blockers.",
      endpoints: [
        { method: "POST", path: "/api/v1/teams/:team_id/projects/:project_id/issues/:issue_id/comments", summary: "Add a comment (automatically notifies @mentioned users).", auth: true, body: '{"body": "Looks good @jane"}' },
        { method: "POST", path: "/api/v1/teams/:team_id/projects/:project_id/issues/:issue_id/comments/:comment_id/reactions", summary: "Add an emoji reaction to a comment.", auth: true, body: '{"emoji": "👍"}' },
        { method: "POST", path: "/api/v1/teams/:team_id/projects/:project_id/issues/:issue_id/subtasks", summary: "Add a checklist subtask to an issue.", auth: true, body: '{"title": "Write unit specs"}' },
        { method: "PATCH", path: "/api/v1/teams/:team_id/projects/:project_id/issues/:issue_id/subtasks/:id/toggle", summary: "Toggle completion status on a subtask.", auth: true },
        { method: "POST", path: "/api/v1/teams/:team_id/projects/:project_id/issues/:issue_id/attachments", summary: "Upload a file attachment (multipart/form-data, max 10MB).", auth: true },
        { method: "POST", path: "/api/v1/teams/:team_id/projects/:project_id/issues/:issue_id/dependencies", summary: "Link a blocking issue (with automatic cycle detection).", auth: true, body: '{"blocker_id": 4}' },
        { method: "POST", path: "/api/v1/teams/:team_id/projects/:project_id/issues/:issue_id/worklogs", summary: "Log time spent on an issue in minutes.", auth: true, body: '{"minutes": 45, "note": "Debugging cache key"}' }
      ]
    },
    {
      id: "automation",
      title: "Sprints, Labels, Templates, Webhooks & Search",
      description: "Plan sprints, manage labels and templates, subscribe to webhooks, and search across workspaces.",
      endpoints: [
        { method: "POST", path: "/api/v1/teams/:team_id/projects/:project_id/sprints", summary: "Create a new sprint with goal and date range.", auth: true, body: '{"name": "Sprint 4", "goal": "Launch v2"}' },
        { method: "PATCH", path: "/api/v1/teams/:team_id/projects/:project_id/sprints/:id/start", summary: "Transition a planned sprint to active.", auth: true },
        { method: "POST", path: "/api/v1/teams/:team_id/projects/:project_id/labels", summary: "Create a custom color label.", auth: true, body: '{"name": "Bug", "color": "#ef4444"}' },
        { method: "POST", path: "/api/v1/teams/:team_id/projects/:project_id/issue_templates", summary: "Create a reusable issue template.", auth: true, body: '{"name": "Bug Report", "default_priority": "high"}' },
        { method: "POST", path: "/api/v1/teams/:team_id/projects/:project_id/webhooks", summary: "Register an HMAC-SHA256 signed outgoing webhook.", auth: true, body: '{"url": "https://hooks.example.com/events", "events": ["issue.created"]}' },
        { method: "GET", path: "/api/v1/search?q=login", summary: "Search issues and comments across all accessible projects.", auth: true },
        { method: "GET", path: "/api/v1/notifications", summary: "List notifications for the current user.", auth: true }
      ]
    }
  ].freeze

  def index
    @query = params[:q].to_s.strip.downcase
    @method_filter = params[:http_method].to_s.upcase
    @groups = ENDPOINT_GROUPS.filter_map do |group|
      matched = group[:endpoints].select do |ep|
        matches_q = @query.blank? || ep[:path].downcase.include?(@query) || ep[:summary].downcase.include?(@query) || ep[:method].downcase.include?(@query)
        matches_m = @method_filter.blank? || ep[:method] == @method_filter
        matches_q && matches_m
      end
      group.merge(endpoints: matched) if matched.any?
    end
  end

  def postman_collection
    items = ENDPOINT_GROUPS.flat_map do |group|
      group[:endpoints].map do |ep|
        {
          name: "#{ep[:method]} #{ep[:path]}",
          request: {
            method: ep[:method],
            header: ep[:auth] ? [ { key: "Authorization", value: "Bearer {{token}}" } ] : [],
            url: "{{base_url}}#{ep[:path]}"
          }
        }
      end
    end
    collection = {
      info: { name: "BugTrackr REST API v1", schema: "https://schema.getpostman.com/json/collection/v2.1.0/collection.json" },
      item: items
    }
    send_data JSON.pretty_generate(collection), filename: "bugtrackr-api-v1.postman_collection.json", type: "application/json; charset=utf-8"
  end
end
