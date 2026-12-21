class PlaybookLauncher
  PLAYBOOKS = [
    {
      key: "security_audit",
      name: "Security & Access Hardening Audit",
      category: "Security",
      summary: "4-stage sequential security review covering auth tokens, tenant boundaries, webhooks, and sign-off.",
      steps: [
        {
          title: "Audit authentication session & token expiration policies",
          priority: "critical",
          description: "Review session lifetimes, password complexity, and revoked user access guards.",
          subtasks: [ "Inspect session timeout rules", "Verify banned user revocation", "Document auth findings" ]
        },
        {
          title: "Verify multi-team tenant & project boundary isolation",
          priority: "high",
          description: "Confirm all project, sprint, and issue endpoints enforce team membership scoping.",
          subtasks: [ "Audit read endpoints", "Audit bulk mutation actions", "Verify invitation token checks" ]
        },
        {
          title: "Review webhook HMAC signatures & outbound payload safety",
          priority: "high",
          description: "Ensure webhook secrets sign payloads and exclude sensitive user fields.",
          subtasks: [ "Validate signature header format", "Check retry timeout bounds" ]
        },
        {
          title: "Complete security regression verification & sign-off",
          priority: "medium",
          description: "Run automated static scans and publish final hardening summary.",
          subtasks: [ "Run security scanner", "Archive audit sign-off report" ]
        }
      ]
    },
    {
      key: "release_train",
      name: "Production Release Train",
      category: "Delivery",
      summary: "End-to-end release sequence from scope freeze through staging verification, rollout, and notes.",
      steps: [
        {
          title: "Freeze release scope & verify schema compatibility",
          priority: "high",
          description: "Lock candidate issues and confirm zero breaking data changes.",
          subtasks: [ "Tag release scope", "Verify backward compatibility", "Confirm rollback procedure" ]
        },
        {
          title: "Execute staging smoke suite & critical path walkthrough",
          priority: "high",
          description: "Validate core Kanban, sprint, and API flows against staging.",
          subtasks: [ "Test issue lifecycle", "Test exports & webhooks", "Check error logs" ]
        },
        {
          title: "Deploy production release & monitor SLA telemetry",
          priority: "critical",
          description: "Roll out production build and watch latency and error budgets.",
          subtasks: [ "Promote production artifact", "Monitor health endpoint for 30m" ]
        },
        {
          title: "Publish release notes & close sprint milestone",
          priority: "medium",
          description: "Compile shipped changelog items and notify stakeholders.",
          subtasks: [ "Generate Markdown release notes", "Announce release to team" ]
        }
      ]
    },
    {
      key: "performance_sprint",
      name: "Latency & Query Optimization Initiative",
      category: "Performance",
      summary: "3-stage profiling, indexing/eager-loading optimization, and load verification chain.",
      steps: [
        {
          title: "Profile high-traffic views & identify query hotspots",
          priority: "high",
          description: "Capture baseline P50/P95 response times and N+1 query candidates.",
          subtasks: [ "Measure board & search queries", "Rank top 5 slowest views" ]
        },
        {
          title: "Apply batch eager loading & query optimizations",
          priority: "high",
          description: "Eliminate redundant queries and tighten payload allocations.",
          subtasks: [ "Add association preloading", "Verify pagination limits" ]
        },
        {
          title: "Benchmark post-optimization P95 latency gains",
          priority: "medium",
          description: "Compare before/after timings and record throughput gains.",
          subtasks: [ "Run comparative benchmark", "Record latency delta" ]
        }
      ]
    },
    {
      key: "onboarding_rollout",
      name: "Feature Launch & Customer Rollout",
      category: "Product",
      summary: "3-stage launch readiness workflow covering UX polish, operational readiness, and documentation.",
      steps: [
        {
          title: "Finalize UX copy, empty states, and accessibility checks",
          priority: "medium",
          description: "Review light/dark theme contrast, responsive layouts, and empty-project guidance.",
          subtasks: [ "Check light and dark themes", "Verify keyboard & form labels" ]
        },
        {
          title: "Verify operational alerts & fallback handling",
          priority: "high",
          description: "Confirm graceful handling of edge inputs and external service timeouts.",
          subtasks: [ "Test empty & boundary inputs", "Verify error flash messages" ]
        },
        {
          title: "Publish user guide & announce general availability",
          priority: "low",
          description: "Update help center entries and product changelog.",
          subtasks: [ "Update Help & FAQ", "Add Changelog entry" ]
        }
      ]
    }
  ].freeze

  def initialize(project:)
    @project = project
  end

  def catalog
    PLAYBOOKS
  end

  def launch!(playbook_key:, actor:, prefix: nil, sprint: nil)
    blueprint = PLAYBOOKS.find { |p| p[:key] == playbook_key.to_s }
    raise ArgumentError, "Unknown playbook blueprint" unless blueprint

    entry_column = @project.columns.order(:position).first
    raise ArgumentError, "Create at least one board column before launching a playbook" unless entry_column

    tag_prefix = prefix.to_s.strip.present? ? "[#{prefix.to_s.strip}] " : ""
    created_issues = []

    ActiveRecord::Base.transaction do
      previous_issue = nil

      blueprint[:steps].each do |step|
        issue = entry_column.issues.create!(
          title: "#{tag_prefix}#{step[:title]}",
          description: step[:description],
          priority: step[:priority],
          sprint: sprint
        )

        step[:subtasks].each_with_index do |st_title, idx|
          issue.subtasks.create!(title: st_title, position: idx + 1)
        end

        if previous_issue
          issue.issue_dependencies.create!(blocker: previous_issue)
        end

        issue.record_activity!(
          user: actor,
          action: "created",
          metadata: { playbook: blueprint[:key], column: entry_column.name }
        )

        created_issues << issue
        previous_issue = issue
      end
    end

    created_issues
  end
end
