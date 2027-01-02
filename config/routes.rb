Rails.application.routes.draw do
  mount Rswag::Ui::Engine => "/api-docs"
  mount Rswag::Api::Engine => "/api-docs"
  mount ActionCable.server => "/cable"

  root to: "web/home#index"

  scope module: :web, as: :web do
    get "home", to: "home#index"
    get "status", to: "home#status"
    get "sitemap.xml", to: "home#sitemap", defaults: { format: "xml" }
    get ".well-known/security.txt", to: "home#security_txt"
    get "robots.txt", to: "home#robots"
    get "humans.txt", to: "home#humans"
    get "manifest.webmanifest", to: "home#manifest"
    get ".well-known/health", to: "home#well_known_health"
    get ".well-known/change-password", to: "home#change_password_redirect"
    get "ads.txt", to: "home#ads_txt"
    get "healthz", to: "home#healthz"
    get "livez", to: "home#livez"
    get "readyz", to: "home#readyz"
    get "ping.txt", to: "home#ping_txt"
    get "time.json", to: "home#server_time"
    get "version.json", to: "home#version_json"
    get "info.json", to: "home#info_json"
    get "heartbeat.json", to: "home#heartbeat_json"
    get "ok.txt", to: "home#ok_txt"
    get "ready.json", to: "home#ready_json"
    get "alive.json", to: "home#alive_json"
    get "status/up.json", to: "home#status_up_json"
    get "status/ready.json", to: "home#status_ready_json"
    get "status/health.json", to: "home#status_health_json"
    get "status/ping.json", to: "home#status_ping_json"
    get "status/info.json", to: "home#status_info_json"
    get "status/version.json", to: "home#status_version_json"
    get "status/metrics.json", to: "home#status_metrics_json"
    get "status/build.json", to: "home#status_build_json"
    get "status.txt", to: "home#status_txt"
    get "docs", to: "docs#index"
    get "docs/postman", to: "docs#postman_collection", as: :docs_postman
    get "board", to: "boards#index"
    post "board/density", to: "boards#toggle_density", as: :board_density
    get "login", to: "sessions#new"
    post "login", to: "sessions#create"
    get "register", to: "sessions#register"
    post "register", to: "sessions#create_registration"
    get "forgot_password", to: "sessions#forgot_password"
    post "forgot_password", to: "sessions#send_reset_link"
    get "reset_password", to: "sessions#reset_password"
    patch "reset_password", to: "sessions#update_password_reset"
    delete "logout", to: "sessions#destroy"

    post "quick_setup", to: "boards#quick_setup"
    post "teams", to: "boards#create_team"
    post "projects", to: "boards#create_project"
    post "columns", to: "boards#create_column"
    patch "columns/:id", to: "boards#update_column", as: :update_column
    patch "columns/:id/reorder", to: "boards#reorder_column", as: :reorder_column
    delete "columns/:id", to: "boards#destroy_column", as: :destroy_column
    post "columns/:id/quick_issue", to: "boards#quick_create_issue", as: :quick_create_issue

    resources :issues, only: [ :new, :create, :show, :update, :destroy ] do
      member do
        get :export_md
        get :export_json
        patch :move
        post :clone
        post :assign_me
        post :mark_done
        patch :quick_priority
        patch :quick_due
        patch :advance_stage
        post :complete_all_subtasks
        delete :clear_completed_subtasks
        post :comments, action: :create_comment
        delete "comments/:comment_id", action: :destroy_comment, as: :destroy_comment
        post :subtasks, action: :create_subtask
        patch "subtasks/:subtask_id/toggle", action: :toggle_subtask, as: :toggle_subtask
        delete "subtasks/:subtask_id", action: :destroy_subtask, as: :destroy_subtask
        post :worklogs, action: :create_worklog
        delete "worklogs/:worklog_id", action: :destroy_worklog, as: :destroy_worklog
        post :watch, action: :toggle_watch
        post :bookmark, action: :toggle_bookmark
        post :labels, action: :add_label, as: :add_label
        delete "labels/:label_id", action: :remove_label, as: :remove_label
        post :attachments, action: :upload_attachment
        delete "attachments/:attachment_id", action: :destroy_attachment, as: :destroy_attachment
        post :dependencies, action: :add_dependency, as: :add_dependency
        delete "dependencies/:blocker_id", action: :remove_dependency, as: :remove_dependency
        post "comments/:comment_id/reactions", action: :toggle_reaction, as: :toggle_reaction
      end
    end

    get "dashboard", to: "views#dashboard"
    post "dashboard/quick_issue", to: "views#dashboard_quick_issue", as: :dashboard_quick_issue
    get "activity", to: "views#activity"
    get "activity/export_csv", to: "views#export_activity_csv", as: :export_activity_csv
    get "issues_list", to: "views#issues_list"
    get "issues_list/export_csv", to: "views#export_issues_list_csv", as: :export_issues_list_csv
    post "issues/bulk", to: "views#bulk_issues", as: :bulk_issues
    get "calendar", to: "views#calendar"
    get "calendar/export_ics", to: "views#export_calendar_ics", as: :calendar_export_ics
    get "sprints/:id", to: "views#sprint_detail", as: :sprint_detail
    patch "sprints/:id", to: "views#update_sprint_detail", as: :update_sprint_detail
    get "sprints/:id/export_md", to: "views#export_sprint_md", as: :export_sprint_md
    post "sprints/:id/issues", to: "views#assign_sprint_issue", as: :assign_sprint_issue
    delete "sprints/:id/issues/:issue_id", to: "views#remove_sprint_issue", as: :remove_sprint_issue
    get "time_reports", to: "views#time_reports"
    get "time_reports/export_csv", to: "views#export_timesheet_csv", as: :export_timesheet_csv
    get "time_reports/export_md", to: "views#export_timesheet_md", as: :export_timesheet_md
    get "settings", to: "views#settings"
    patch "settings/project", to: "views#update_project_settings", as: :update_project_settings
    post "settings/clone_project", to: "views#clone_project", as: :clone_project
    delete "settings/project", to: "views#destroy_project", as: :destroy_project
    patch "settings/team", to: "views#update_team_settings", as: :update_team_settings
    post "settings/columns", to: "views#create_settings_column", as: :create_settings_column
    get "export_json", to: "views#export_json", as: :export_json
    get "my_tasks", to: "views#my_tasks"
    get "my_tasks/export_md", to: "views#export_my_tasks_md", as: :export_my_tasks_md
    post "my_tasks/:id/complete", to: "views#complete_my_task", as: :complete_my_task
    get "status_report", to: "views#status_report"
    get "status_report/export_md", to: "views#export_status_report_md", as: :export_status_report_md
    get "help", to: "views#help"
    get "changelog", to: "views#changelog"
    get "triage", to: "views#triage"
    patch "triage/:id/claim", to: "views#claim_issue", as: :claim_issue
    get "workload", to: "views#workload"
    get "deadlines", to: "views#deadlines"
    patch "deadlines/:id/snooze", to: "views#snooze_issue", as: :snooze_issue
    get "jump", to: "views#jump"
    get "matrix", to: "views#matrix"
    patch "matrix/:id/priority", to: "views#set_priority", as: :matrix_priority
    get "mentions", to: "views#mentions"
    get "mentions/export_md", to: "views#export_mentions_md", as: :export_mentions_md
    get "directory", to: "views#directory"
    get "directory/export_csv", to: "views#export_directory_csv", as: :export_directory_csv
    get "velocity", to: "views#velocity"
    get "velocity/export_csv", to: "views#export_velocity_csv", as: :export_velocity_csv
    get "watchlist", to: "views#watchlist"
    get "watchlist/export_md", to: "views#export_watchlist_md", as: :export_watchlist_md
    delete "watchlist/:id", to: "views#unwatch_item", as: :unwatch_item
    get "focus", to: "views#focus"
    post "focus/:id/pomodoro", to: "views#log_pomodoro", as: :focus_pomodoro
    post "focus/:id/note", to: "views#focus_note", as: :focus_note
    get "release_notes", to: "views#release_notes"
    get "release_notes/download", to: "views#download_release_notes", as: :release_notes_download
    get "standup", to: "insights#standup"
    get "standup/download", to: "insights#download_standup", as: :standup_download
    get "blockers", to: "insights#blockers"
    patch "blockers/:id/resolve", to: "insights#resolve_blocker", as: :resolve_blocker
    get "leaderboard", to: "insights#leaderboard"
    get "health", to: "insights#health"
    get "roadmap", to: "insights#roadmap"
    get "stale", to: "insights#stale"
    patch "stale/:id/bump", to: "insights#bump_issue", as: :bump_issue
    get "files", to: "insights#files"
    get "label_insights", to: "insights#label_insights"
    get "digest", to: "insights#digest"
    get "digest/download", to: "insights#download_digest", as: :digest_download
    get "import", to: "insights#import"
    post "import", to: "insights#run_import"
    post "import/json", to: "insights#import_json", as: :import_json
    get "portfolio", to: "insights#portfolio"
    get "throughput", to: "insights#throughput"
    get "duplicates", to: "insights#duplicates"
    patch "duplicates/:id/close", to: "insights#close_duplicate", as: :close_duplicate
    get "my_timesheet", to: "insights#my_timesheet"
    post "my_timesheet/log", to: "insights#log_personal_time", as: :my_timesheet_log
    get "my_timesheet/export_csv", to: "insights#export_my_timesheet_csv", as: :my_timesheet_export
    get "swimlanes", to: "workflows#swimlanes"
    get "backlog", to: "workflows#backlog"
    patch "backlog/:id/groom", to: "workflows#groom_issue", as: :groom_issue
    get "retro", to: "workflows#retro"
    post "retro/rollover", to: "workflows#rollover_sprint", as: :retro_rollover
    get "retro/download", to: "workflows#download_retro", as: :retro_download
    get "sla", to: "workflows#sla"
    get "checklists", to: "workflows#checklists"
    patch "checklists/:id/toggle", to: "workflows#toggle_checklist_item", as: :toggle_checklist_item
    get "heatmap", to: "workflows#heatmap"
    get "heatmap/export_csv", to: "workflows#export_heatmap_csv", as: :export_heatmap_csv
    get "bottlenecks", to: "workflows#bottlenecks"
    get "planner", to: "workflows#planner"
    patch "planner/:id/schedule", to: "workflows#schedule_issue", as: :planner_schedule
    get "commands", to: "workflows#commands"
    get "completed", to: "workflows#completed"
    patch "completed/:id/reopen", to: "workflows#reopen_completed", as: :reopen_completed
    get "completed/export_csv", to: "workflows#export_completed_csv", as: :completed_export_csv
    get "completed/export_md", to: "workflows#export_completed_md", as: :completed_export_md
    get "invitations", to: "workflows#invitations"
    delete "invitations/:id/decline", to: "workflows#decline_invitation", as: :decline_invitation
    get "compare", to: "workflows#compare"
    post "compare/merge", to: "workflows#merge_issues", as: :merge_issues
    get "critical_path", to: "workflows#critical_path"
    get "members/:id", to: "workflows#member_spotlight", as: :member_spotlight
    get "emails", to: "workflows#emails"
    post "emails/send_test", to: "workflows#send_test_email", as: :send_test_email
    get "audit_log", to: "workflows#audit_log"
    get "audit_log/export_csv", to: "workflows#export_audit_csv", as: :export_audit_csv
    get "risks", to: "workflows#risks"
    patch "risks/:id/mitigate", to: "workflows#mitigate_risk", as: :mitigate_risk
    get "forecast", to: "intelligence#forecast"
    get "burndown", to: "intelligence#burndown"
    get "auto_triage", to: "intelligence#auto_triage"
    post "auto_triage/apply_all", to: "intelligence#apply_all_triage", as: :apply_all_triage
    post "auto_triage/:id/apply", to: "intelligence#apply_triage", as: :apply_triage
    get "rebalance", to: "intelligence#rebalance"
    post "rebalance/apply_plan", to: "intelligence#apply_rebalance_plan", as: :apply_rebalance_plan
    patch "rebalance/:id/transfer", to: "intelligence#execute_transfer", as: :execute_transfer
    get "query", to: "intelligence#query_console", as: :query_console
    get "query/export_csv", to: "intelligence#export_query_csv", as: :export_query_csv
    get "dependency_graph", to: "intelligence#dependency_graph"
    get "dependency_graph/export_dot", to: "intelligence#export_dependency_dot", as: :export_dependency_dot
    post "dependency_graph/link", to: "intelligence#link_dependency", as: :link_dependency_graph
    get "hygiene", to: "intelligence#hygiene"
    post "hygiene/fix", to: "intelligence#fix_hygiene_rule", as: :fix_hygiene_rule
    get "cfd", to: "intelligence#cfd"
    get "sprint_composer", to: "intelligence#sprint_composer"
    post "sprint_composer/commit", to: "intelligence#commit_composed_sprint", as: :commit_sprint_composer
    get "dossier", to: "intelligence#dossier"
    get "dossier/download", to: "intelligence#download_dossier", as: :download_dossier
    get "collaboration", to: "intelligence#collaboration"
    get "budget", to: "intelligence#budget"
    get "budget/export_csv", to: "intelligence#export_budget_csv", as: :export_budget_csv
    get "cycle_time", to: "operations#cycle_time"
    get "incidents", to: "operations#incidents"
    post "incidents/declare", to: "operations#declare_incident", as: :declare_incident
    get "feeds", to: "operations#feeds"
    get "feeds/project.atom", to: "operations#atom_feed", as: :project_atom_feed
    get "playbooks", to: "operations#playbooks"
    post "playbooks/launch", to: "operations#launch_playbook", as: :launch_playbook
    get "my_review", to: "operations#my_review"
    get "my_review/download", to: "operations#download_my_review", as: :download_my_review
    get "benchmarks", to: "operations#benchmarks"
    get "gantt", to: "operations#gantt"
    get "decisions", to: "operations#decisions"
    post "decisions", to: "operations#record_decision"
    get "decisions/download", to: "operations#download_decisions", as: :download_decisions
    get "sprint_health", to: "operations#sprint_health"
    get "grid_edit", to: "operations#grid_edit"
    patch "grid_edit", to: "operations#save_grid_edit", as: :save_grid_edit
    get "sprint_diff", to: "operations#sprint_diff"
    get "stakeholder_brief", to: "operations#stakeholder_brief"
    get "stakeholder_brief/download", to: "operations#download_stakeholder_brief", as: :download_stakeholder_brief
    get "delivery_pulse", to: "governance#delivery_pulse"
    get "okrs", to: "governance#okrs"
    get "complexity", to: "governance#complexity"
    post "complexity/:id/split", to: "governance#split_epic", as: :split_epic
    get "handoff", to: "governance#handoff"
    get "handoff/download", to: "governance#download_handoff", as: :download_handoff
    get "api_console", to: "governance#api_console"
    get "markdown_import", to: "governance#markdown_import"
    post "markdown_import", to: "governance#run_markdown_import", as: :run_markdown_import
    get "questions", to: "governance#questions"
    post "questions/:issue_id/reply", to: "governance#reply_question", as: :reply_question
    get "cleanup", to: "governance#cleanup"
    post "cleanup/run", to: "governance#run_cleanup", as: :run_cleanup
    get "release_gate", to: "governance#release_gate"
    get "release_gate/download", to: "governance#download_release_gate", as: :download_release_gate
    get "daily_planner", to: "governance#daily_planner"
    get "recurring", to: "governance#recurring"
    post "recurring/spawn", to: "governance#spawn_recurring", as: :spawn_recurring
    get "onboarding", to: "governance#onboarding"
    get "sla_monitor", to: "governance#sla_monitor"
    post "sla_monitor/:id/escalate", to: "governance#escalate_sla", as: :escalate_sla
    get "capacity", to: "governance#capacity"
    get "changelog_builder", to: "governance#changelog_builder"
    get "changelog_builder/download", to: "governance#download_changelog_builder", as: :download_changelog_builder
    get "retro_actions", to: "governance#retro_actions"
    post "retro_actions/promote", to: "governance#promote_retro_action", as: :promote_retro_action
    get "blocker_audit", to: "governance#blocker_audit"
    get "scope_creep", to: "governance#scope_creep"
    get "label_audit", to: "governance#label_audit"
    get "escalation_radar", to: "governance#escalation_radar"
    post "escalation_radar/:id/bump", to: "governance#bump_escalation_radar", as: :bump_escalation_radar
    get "grooming", to: "governance#grooming"
    get "sprint_rollover", to: "governance#sprint_rollover"
    post "sprint_rollover/execute", to: "governance#execute_sprint_rollover", as: :execute_sprint_rollover
    get "dormant_issues", to: "governance#dormant_issues"
    post "dormant_issues/:id/nudge", to: "governance#nudge_dormant_issue", as: :nudge_dormant_issue
    post "dormant_issues/:id/archive", to: "governance#archive_dormant_issue", as: :archive_dormant_issue
    get "deploy_guard", to: "governance#deploy_guard"
    get "kudos", to: "governance#kudos"
    get "template_audit", to: "governance#template_audit"
    get "scorecard", to: "governance#scorecard"
    get "duplicate_finder", to: "governance#duplicate_finder"
    get "after_hours", to: "governance#after_hours"
    get "unassigned_urgent", to: "governance#unassigned_urgent"
    post "unassigned_urgent/:id/claim", to: "governance#claim_unassigned_urgent", as: :claim_unassigned_urgent
    get "hotspots", to: "governance#hotspots"
    get "issue_splitter", to: "governance#issue_splitter"
    post "issue_splitter/:id/clone_companion", to: "governance#clone_companion_issue", as: :clone_companion_issue
    get "milestone_summary", to: "governance#milestone_summary"
    get "storage_audit", to: "governance#storage_audit"
    get "velocity_band", to: "governance#velocity_band"
    get "priority_skew", to: "governance#priority_skew"
    get "commitment_ratio", to: "governance#commitment_ratio"
    get "silo_detector", to: "governance#silo_detector"
    get "overdue_digest", to: "governance#overdue_digest"
    get "overdue_digest/download", to: "governance#download_overdue_digest", as: :download_overdue_digest
    get "bulk_priority", to: "governance#bulk_priority"
    post "bulk_priority/apply", to: "governance#apply_bulk_priority", as: :apply_bulk_priority
    get "activity_pulse", to: "governance#activity_pulse"
    get "watcher_audit", to: "governance#watcher_audit"
    get "weekend_risk", to: "governance#weekend_risk"
    get "acceptance_audit", to: "governance#acceptance_audit"
    get "load_balance", to: "governance#load_balance"
    get "subtask_progress", to: "governance#subtask_progress"
    get "response_sla", to: "governance#response_sla"
    get "orphan_finder", to: "governance#orphan_finder"
    post "orphan_finder/:id/assign_active_sprint", to: "governance#assign_orphan_active_sprint", as: :assign_orphan_active_sprint
    get "json_backup", to: "governance#json_backup"
    get "json_backup/download", to: "governance#download_json_backup", as: :download_json_backup
    get "sprint_seeder", to: "governance#sprint_seeder"
    post "sprint_seeder/create", to: "governance#create_seeded_sprint", as: :create_seeded_sprint
    get "momentum", to: "governance#momentum"
    get "worklog_burn", to: "governance#worklog_burn"
    get "carryover_risk", to: "governance#carryover_risk"
    get "label_contrast", to: "governance#label_contrast"
    get "crunch_radar", to: "governance#crunch_radar"
    get "contributor_matrix", to: "governance#contributor_matrix"
    get "bulk_archive", to: "governance#bulk_archive"
    post "bulk_archive/execute", to: "governance#execute_bulk_archive", as: :execute_bulk_archive
    get "webhook_health", to: "governance#webhook_health"
    get "exec_summary", to: "governance#exec_summary"
    get "exec_summary/download", to: "governance#download_exec_summary", as: :download_exec_summary
    get "sprint_summary", to: "governance#sprint_summary"
    get "quick_clone", to: "governance#quick_clone"
    post "quick_clone/:id/duplicate", to: "governance#duplicate_quick_clone", as: :duplicate_quick_clone
    get "capacity_heatmap", to: "governance#capacity_heatmap"
    get "filter_audit", to: "governance#filter_audit"
    get "access_matrix", to: "governance#access_matrix"
    get "aging_buckets", to: "governance#aging_buckets"
    get "column_bottleneck", to: "governance#column_bottleneck"
    get "issue_churn", to: "governance#issue_churn"
    get "mention_tracker", to: "governance#mention_tracker"
    get "scope_stability", to: "governance#scope_stability"
    get "readiness_export", to: "governance#readiness_export"
    get "readiness_export/download", to: "governance#download_readiness_export", as: :download_readiness_export
    get "bulk_label", to: "governance#bulk_label"
    post "bulk_label/apply", to: "governance#apply_bulk_label", as: :apply_bulk_label
    get "spec_clarity", to: "governance#spec_clarity"
    get "unassigned_scope", to: "governance#unassigned_scope"
    get "label_pairs", to: "governance#label_pairs"
    get "flow_alignment", to: "governance#flow_alignment"
    get "member_activity", to: "governance#member_activity"
    get "quick_escalate", to: "governance#quick_escalate"
    post "quick_escalate/:id/bump", to: "governance#bump_quick_escalate", as: :bump_quick_escalate
    get "milestone_snapshot", to: "governance#milestone_snapshot"
    get "config_health", to: "governance#config_health"
    get "velocity_consistency", to: "governance#velocity_consistency"
    get "unlabeled_sweep", to: "governance#unlabeled_sweep"
    post "unlabeled_sweep/apply", to: "governance#apply_unlabeled_sweep", as: :apply_unlabeled_sweep
    get "comment_leaders", to: "governance#comment_leaders"
    get "due_adherence", to: "governance#due_adherence"
    get "prefix_coverage", to: "governance#prefix_coverage"
    get "chain_depth", to: "governance#chain_depth"
    get "sprint_control", to: "governance#sprint_control"
    post "sprint_control/:id/start", to: "governance#start_sprint_control", as: :start_sprint_control
    post "sprint_control/:id/complete", to: "governance#complete_sprint_control", as: :complete_sprint_control
    get "health_brief", to: "governance#health_brief"
    get "health_brief/download", to: "governance#download_health_brief", as: :download_health_brief
    get "carryover_trend", to: "governance#carryover_trend"
    get "load_alerts", to: "governance#load_alerts"
    get "empty_checklists", to: "governance#empty_checklists"
    get "activity_export", to: "governance#activity_export"
    get "activity_export/download", to: "governance#download_activity_export", as: :download_activity_export
    get "label_heatmap", to: "governance#label_heatmap"
    get "sprint_readiness", to: "governance#sprint_readiness"
    get "bulk_due_date", to: "governance#bulk_due_date"
    post "bulk_due_date/apply", to: "governance#apply_bulk_due_date", as: :apply_bulk_due_date
    get "completion_eta", to: "governance#completion_eta"
    get "repo_badges", to: "governance#repo_badges"
    get "moving_avg", to: "governance#moving_avg"
    get "blocker_export", to: "governance#blocker_export"
    get "blocker_export/download", to: "governance#download_blocker_export", as: :download_blocker_export
    get "high_alerts", to: "governance#high_alerts"
    get "label_palette", to: "governance#label_palette"
    get "word_count_audit", to: "governance#word_count_audit"
    get "fairness_gauge", to: "governance#fairness_gauge"
    get "bulk_downgrade", to: "governance#bulk_downgrade"
    post "bulk_downgrade/apply", to: "governance#apply_bulk_downgrade", as: :apply_bulk_downgrade
    get "burndown_grade", to: "governance#burndown_grade"
    get "blocker_escalate", to: "governance#blocker_escalate"
    post "blocker_escalate/:id/bump", to: "governance#bump_blocker_escalate", as: :bump_blocker_escalate
    get "idle_members", to: "governance#idle_members"
    get "label_naming", to: "governance#label_naming"
    get "weekday_throughput", to: "governance#weekday_throughput"
    get "subtask_bottlenecks", to: "governance#subtask_bottlenecks"
    get "sprint_pull", to: "governance#sprint_pull"
    post "sprint_pull/execute", to: "governance#execute_sprint_pull", as: :execute_sprint_pull
    get "governance_export", to: "governance#governance_export"
    get "governance_export/download", to: "governance#download_governance_export", as: :download_governance_export
    get "stale_sprints", to: "governance#stale_sprints"
    get "orphan_subtasks", to: "governance#orphan_subtasks"
    post "orphan_subtasks/resolve", to: "governance#resolve_orphan_subtasks", as: :resolve_orphan_subtasks
    get "priority_drift", to: "governance#priority_drift"
    get "comment_ratio", to: "governance#comment_ratio"
    get "velocity_forecast", to: "governance#velocity_forecast"
    get "auto_assign_unassigned", to: "governance#auto_assign_unassigned"
    post "auto_assign_unassigned/run", to: "governance#run_auto_assign_unassigned", as: :run_auto_assign_unassigned
    get "due_clusters", to: "governance#due_clusters"
    get "quick_digest", to: "governance#quick_digest"
    get "quick_digest/download", to: "governance#download_quick_digest", as: :download_quick_digest
    get "backlog_age", to: "governance#backlog_age"
    get "sprint_churn", to: "governance#sprint_churn"
    get "checklist_completion", to: "governance#checklist_completion"
    get "top_commenters", to: "governance#top_commenters"
    get "unlinked_blockers", to: "governance#unlinked_blockers"
    get "zero_worklog", to: "governance#zero_worklog"
    get "critical_escalation", to: "governance#critical_escalation"
    post "critical_escalation/:id/promote", to: "governance#promote_critical_escalation", as: :promote_critical_escalation
    get "retro_export", to: "governance#retro_export"
    get "retro_export/download", to: "governance#download_retro_export", as: :download_retro_export
    get "schema_inspector", to: "governance#schema_inspector"
    get "security_audit", to: "governance#security_audit"
    get "queue_inspector", to: "governance#queue_inspector"
    get "routes_explorer", to: "governance#routes_explorer"
    get "runtime_info", to: "governance#runtime_info"
    get "integrity_check", to: "governance#integrity_check"
    get "headers_inspector", to: "governance#headers_inspector"
    get "cache_inspector", to: "governance#cache_inspector"
    get "storage_inspector", to: "governance#storage_inspector"
    get "jwt_inspector", to: "governance#jwt_inspector"
    get "tech_dossier", to: "governance#tech_dossier"
    get "tech_dossier/download", to: "governance#download_tech_dossier", as: :download_tech_dossier
    get "db_benchmark", to: "governance#db_benchmark", as: :db_benchmark
    get "crypto_check", to: "governance#crypto_check", as: :crypto_check
    get "env_checklist", to: "governance#env_checklist", as: :env_checklist
    get "openapi_summary", to: "governance#openapi_summary", as: :openapi_summary
    get "webhook_playground", to: "governance#webhook_playground", as: :webhook_playground
    get "sla_breach_scan", to: "governance#sla_breach_scan", as: :sla_breach_scan
    get "db_table_stats", to: "governance#db_table_stats", as: :db_table_stats
    get "json_validator", to: "governance#json_validator", as: :json_validator
    get "password_audit", to: "governance#password_audit", as: :password_audit
    get "regex_tester", to: "governance#regex_tester", as: :regex_tester
    get "encoding_tool", to: "governance#encoding_tool", as: :encoding_tool
    get "id_generator", to: "governance#id_generator", as: :id_generator
    get "db_index_audit", to: "governance#db_index_audit", as: :db_index_audit
    get "cron_helper", to: "governance#cron_helper", as: :cron_helper
    get "hash_tool", to: "governance#hash_tool", as: :hash_tool
    get "http_codes", to: "governance#http_codes", as: :http_codes
    get "epoch_tool", to: "governance#epoch_tool", as: :epoch_tool
    get "url_inspector", to: "governance#url_inspector", as: :url_inspector
    get "contrast_check", to: "governance#contrast_check", as: :contrast_check
    get "subnet_calc", to: "governance#subnet_calc", as: :subnet_calc
    get "csv_json_tool", to: "governance#csv_json_tool", as: :csv_json_tool
    get "diff_tool", to: "governance#diff_tool", as: :diff_tool
    get "mime_lookup", to: "governance#mime_lookup", as: :mime_lookup
    get "slug_tool", to: "governance#slug_tool", as: :slug_tool
    get "query_explain", to: "governance#query_explain", as: :query_explain
    get "markdown_preview", to: "governance#markdown_preview", as: :markdown_preview
    get "yaml_json_tool", to: "governance#yaml_json_tool", as: :yaml_json_tool
    get "email_lint", to: "governance#email_lint", as: :email_lint
    get "semver_tool", to: "governance#semver_tool", as: :semver_tool
    get "cors_headers", to: "governance#cors_headers", as: :cors_headers
    get "jwt_builder", to: "governance#jwt_builder", as: :jwt_builder
    get "json_yaml_tool", to: "governance#json_yaml_tool", as: :json_yaml_tool
    get "char_inspector", to: "governance#char_inspector", as: :char_inspector
    get "schema_ddl", to: "governance#schema_ddl", as: :schema_ddl
    get "rate_calc", to: "governance#rate_calc", as: :rate_calc
    get "migrations_view", to: "governance#migrations_view", as: :migrations_view
    get "json_flatten", to: "governance#json_flatten", as: :json_flatten
    get "key_fingerprint", to: "governance#key_fingerprint", as: :key_fingerprint
    get "xml_validator", to: "governance#xml_validator", as: :xml_validator
    get "basic_auth_tool", to: "governance#basic_auth_tool", as: :basic_auth_tool
    get "pool_inspector", to: "governance#pool_inspector", as: :pool_inspector
    get "md_table_tool", to: "governance#md_table_tool", as: :md_table_tool
    get "color_converter", to: "governance#color_converter", as: :color_converter
    get "jwt_claims", to: "governance#jwt_claims", as: :jwt_claims
    get "query_builder", to: "governance#query_builder", as: :query_builder
    get "env_redactor", to: "governance#env_redactor", as: :env_redactor
    get "json_dedupe", to: "governance#json_dedupe", as: :json_dedupe
    get "ip_classifier", to: "governance#ip_classifier", as: :ip_classifier
    get "log_analyzer", to: "governance#log_analyzer", as: :log_analyzer
    get "curl_builder", to: "governance#curl_builder", as: :curl_builder
    get "column_defaults", to: "governance#column_defaults", as: :column_defaults
    get "json_canonical", to: "governance#json_canonical", as: :json_canonical
    get "text_metrics", to: "governance#text_metrics", as: :text_metrics
    get "dsn_parser", to: "governance#dsn_parser", as: :dsn_parser
    get "ua_inspector", to: "governance#ua_inspector", as: :ua_inspector
    get "index_list", to: "governance#index_list", as: :index_list
    get "json_csv_tool", to: "governance#json_csv_tool", as: :json_csv_tool
    get "uuid_inspector", to: "governance#uuid_inspector", as: :uuid_inspector
    get "md_outline", to: "governance#md_outline", as: :md_outline
    get "cache_header_tool", to: "governance#cache_header_tool", as: :cache_header_tool
    get "fk_map", to: "governance#fk_map", as: :fk_map
    get "json_schema_infer", to: "governance#json_schema_infer", as: :json_schema_infer
    get "bitwise_tool", to: "governance#bitwise_tool", as: :bitwise_tool
    get "sla_hours_tool", to: "governance#sla_hours_tool", as: :sla_hours_tool
    get "endpoint_bench", to: "governance#endpoint_bench", as: :endpoint_bench
    get "csv_profiler", to: "governance#csv_profiler", as: :csv_profiler
    get "json_diff_tool", to: "governance#json_diff_tool", as: :json_diff_tool
    get "token_policy_gen", to: "governance#token_policy_gen", as: :token_policy_gen
    get "duration_calc", to: "governance#duration_calc", as: :duration_calc
    get "backoff_sim", to: "governance#backoff_sim", as: :backoff_sim
    get "table_snapshot", to: "governance#table_snapshot", as: :table_snapshot
    get "json_pluck", to: "governance#json_pluck", as: :json_pluck
    get "data_uri_tool", to: "governance#data_uri_tool", as: :data_uri_tool
    get "sql_in_tool", to: "governance#sql_in_tool", as: :sql_in_tool
    get "hmac_tool", to: "governance#hmac_tool", as: :hmac_tool
    get "pk_inspector", to: "governance#pk_inspector", as: :pk_inspector
    get "json_null_audit", to: "governance#json_null_audit", as: :json_null_audit
    get "regex_escape", to: "governance#regex_escape", as: :regex_escape
    get "calendar_calc", to: "governance#calendar_calc", as: :calendar_calc
    get "link_header_tool", to: "governance#link_header_tool", as: :link_header_tool
    get "type_dist", to: "governance#type_dist", as: :type_dist
    get "json_groupby", to: "governance#json_groupby", as: :json_groupby
    get "slug_batch_tool", to: "governance#slug_batch_tool", as: :slug_batch_tool
    get "color_shades", to: "governance#color_shades", as: :color_shades
    get "csp_builder", to: "governance#csp_builder", as: :csp_builder
    get "nullable_audit", to: "governance#nullable_audit", as: :nullable_audit
    get "json_minify", to: "governance#json_minify", as: :json_minify
    get "path_splitter", to: "governance#path_splitter", as: :path_splitter
    get "ms_diff_tool", to: "governance#ms_diff_tool", as: :ms_diff_tool
    get "hsts_builder", to: "governance#hsts_builder", as: :hsts_builder
    get "timestamp_audit", to: "governance#timestamp_audit", as: :timestamp_audit
    get "json_sort_tool", to: "governance#json_sort_tool", as: :json_sort_tool
    get "domain_parser", to: "governance#domain_parser", as: :domain_parser
    get "uuid_batch_tool", to: "governance#uuid_batch_tool", as: :uuid_batch_tool
    get "referrer_policy_tool", to: "governance#referrer_policy_tool", as: :referrer_policy_tool
    get "table_naming_audit", to: "governance#table_naming_audit", as: :table_naming_audit
    get "json_remap", to: "governance#json_remap", as: :json_remap
    get "md_stats", to: "governance#md_stats", as: :md_stats
    get "month_bounds", to: "governance#month_bounds", as: :month_bounds
    get "csp_header_tool", to: "governance#csp_header_tool", as: :csp_header_tool
    get "foreign_key_audit", to: "governance#foreign_key_audit", as: :foreign_key_audit
    get "json_depth_tool", to: "governance#json_depth_tool", as: :json_depth_tool
    get "slugify_batch", to: "governance#slugify_batch", as: :slugify_batch
    get "quarter_bounds", to: "governance#quarter_bounds", as: :quarter_bounds
    get "cors_header_tool", to: "governance#cors_header_tool", as: :cors_header_tool
    get "primary_key_audit", to: "governance#primary_key_audit", as: :primary_key_audit
    get "yaml_validator", to: "governance#yaml_validator", as: :yaml_validator
    get "base64_tool", to: "governance#base64_tool", as: :base64_tool
    get "week_number_tool", to: "governance#week_number_tool", as: :week_number_tool
    get "cache_control_tool", to: "governance#cache_control_tool", as: :cache_control_tool
    get "nullability_audit", to: "governance#nullability_audit", as: :nullability_audit
    get "hex_color_tool", to: "governance#hex_color_tool", as: :hex_color_tool
    get "word_frequency_tool", to: "governance#word_frequency_tool", as: :word_frequency_tool
    get "leap_year_tool", to: "governance#leap_year_tool", as: :leap_year_tool
    get "nosniff_header_tool", to: "governance#nosniff_header_tool", as: :nosniff_header_tool
    get "index_coverage_audit", to: "governance#index_coverage_audit", as: :index_coverage_audit
    get "query_string_tool", to: "governance#query_string_tool", as: :query_string_tool
    get "line_ending_tool", to: "governance#line_ending_tool", as: :line_ending_tool
    get "epoch_duration_tool", to: "governance#epoch_duration_tool", as: :epoch_duration_tool
    get "robots_txt_tool", to: "governance#robots_txt_tool", as: :robots_txt_tool
    get "schema_version_audit", to: "governance#schema_version_audit", as: :schema_version_audit
    get "csv_header_tool", to: "governance#csv_header_tool", as: :csv_header_tool
    get "text_case_tool", to: "governance#text_case_tool", as: :text_case_tool
    get "timezone_offset_tool", to: "governance#timezone_offset_tool", as: :timezone_offset_tool
    get "sitemap_xml_tool", to: "governance#sitemap_xml_tool", as: :sitemap_xml_tool
    get "table_row_audit", to: "governance#table_row_audit", as: :table_row_audit
    get "regex_tester_tool", to: "governance#regex_tester_tool", as: :regex_tester_tool
    get "hash_digest_tool", to: "governance#hash_digest_tool", as: :hash_digest_tool
    get "cidr_range_tool", to: "governance#cidr_range_tool", as: :cidr_range_tool
    get "tls_header_tool", to: "governance#tls_header_tool", as: :tls_header_tool
    get "column_type_audit", to: "governance#column_type_audit", as: :column_type_audit
    get "uuid_v4_tool", to: "governance#uuid_v4_tool", as: :uuid_v4_tool
    get "json_pretty_tool", to: "governance#json_pretty_tool", as: :json_pretty_tool
    get "semver_compare_tool", to: "governance#semver_compare_tool", as: :semver_compare_tool
    get "search", to: "workspace#search"
    get "search/export_csv", to: "workspace#export_search_csv", as: :export_search_csv
    get "bookmarks", to: "workspace#bookmarks"
    get "bookmarks/export_md", to: "workspace#export_bookmarks_md", as: :export_bookmarks_md
    delete "bookmarks/:id", to: "workspace#destroy_bookmark", as: :destroy_bookmark
    get "labels", to: "workspace#labels"
    post "labels", to: "workspace#create_label"
    post "labels/seed_defaults", to: "workspace#seed_default_labels", as: :seed_labels
    delete "labels/purge_unused", to: "workspace#purge_unused_labels", as: :purge_unused_labels
    patch "labels/:id", to: "workspace#update_label", as: :update_label
    delete "labels/:id", to: "workspace#destroy_label", as: :destroy_label
    get "notifications", to: "workspace#notifications"
    patch "notifications/:id/read", to: "workspace#mark_notification_read", as: :mark_notification_read
    patch "notifications/mark_all_read", to: "workspace#mark_all_notifications_read", as: :mark_all_notifications_read
    delete "notifications/clear_read", to: "workspace#clear_read_notifications", as: :clear_read_notifications
    delete "notifications/:id", to: "workspace#destroy_notification", as: :destroy_notification
    get "team", to: "workspace#team"
    post "team/members", to: "workspace#invite_member", as: :invite_member
    patch "team/members/:id", to: "workspace#update_member_role", as: :update_member_role
    delete "team/members/:id", to: "workspace#remove_member", as: :remove_member
    get "team/export_csv", to: "workspace#export_team_csv", as: :export_team_csv
    post "team/invitations", to: "workspace#create_invitation", as: :create_invitation
    post "team/invitations/accept", to: "workspace#accept_invitation", as: :accept_invitation
    delete "team/invitations/:id", to: "workspace#destroy_invitation", as: :destroy_invitation
    get "templates", to: "workspace#templates"
    post "templates", to: "workspace#create_template"
    post "templates/seed_defaults", to: "workspace#seed_default_templates", as: :seed_templates
    get "templates/export_json", to: "workspace#export_templates_json", as: :export_templates_json
    post "templates/:id/clone", to: "workspace#clone_template", as: :clone_template
    patch "templates/:id", to: "workspace#update_template", as: :update_template
    delete "templates/:id", to: "workspace#destroy_template", as: :destroy_template
    get "saved_views", to: "workspace#saved_views"
    post "saved_filters", to: "workspace#create_saved_filter", as: :saved_filters
    patch "saved_filters/:id/toggle_share", to: "workspace#toggle_saved_filter_share", as: :toggle_saved_filter_share
    post "saved_filters/:id/clone", to: "workspace#clone_saved_filter", as: :clone_saved_filter
    delete "saved_filters/:id", to: "workspace#destroy_saved_filter", as: :destroy_saved_filter
    get "export_csv", to: "workspace#export_csv", as: :export_csv
    get "webhooks", to: "workspace#webhooks"
    post "webhooks", to: "workspace#create_webhook"
    post "webhooks/pause_all", to: "workspace#pause_all_webhooks", as: :pause_all_webhooks
    post "webhooks/resume_all", to: "workspace#resume_all_webhooks", as: :resume_all_webhooks
    post "webhooks/verify_signature", to: "workspace#verify_webhook_signature", as: :verify_webhook_signature
    post "webhooks/:id/simulate", to: "workspace#simulate_webhook", as: :simulate_webhook
    patch "webhooks/:id/toggle", to: "workspace#toggle_webhook", as: :toggle_webhook
    post "webhooks/:id/rotate_secret", to: "workspace#rotate_webhook_secret", as: :rotate_webhook_secret
    post "webhooks/:id/test", to: "workspace#test_webhook", as: :test_webhook
    delete "webhooks/:id", to: "workspace#destroy_webhook", as: :destroy_webhook
    get "admin", to: "workspace#admin"
    patch "admin/users/:id/toggle_ban", to: "workspace#admin_toggle_ban", as: :admin_toggle_ban
    patch "admin/users/:id/make_admin", to: "workspace#admin_make_admin", as: :admin_make_admin
    post "theme", to: "workspace#toggle_theme", as: :toggle_theme
    get "sprints", to: "workspace#sprints"
    post "sprints", to: "workspace#create_sprint"
    patch "sprints/:id/start", to: "workspace#start_sprint", as: :start_sprint
    patch "sprints/:id/complete", to: "workspace#complete_sprint", as: :complete_sprint
    delete "sprints/:id", to: "workspace#destroy_sprint", as: :destroy_sprint
    get "analytics", to: "workspace#analytics"
    get "profile", to: "workspace#profile"
    patch "profile", to: "workspace#update_profile"
    patch "profile/password", to: "workspace#update_password"
    post "profile/avatar", to: "workspace#upload_avatar", as: :profile_avatar
    delete "profile/avatar", to: "workspace#remove_avatar"
    get "profile/export", to: "workspace#export_my_data", as: :profile_export
    get "profile/worklogs_csv", to: "workspace#export_my_worklogs_csv", as: :profile_worklogs_csv
    post "profile/api_token", to: "workspace#generate_api_token", as: :profile_api_token
  end

  namespace :api do
    namespace :v1 do
      get "health", to: "health#show"
      get "metrics", to: "metrics#show"
      get "metrics.prom", to: "metrics#show", defaults: { format: "prometheus" }
      get "openapi.json", to: "metrics#openapi_json"
      get "ping", to: "metrics#ping"
      get "version", to: "metrics#version"
      get "ready", to: "metrics#ready"
      get "stats", to: "metrics#stats"
      get "uptime", to: "metrics#uptime"
      get "limits", to: "metrics#limits"
      get "schema", to: "metrics#schema_summary"
      get "counts", to: "metrics#counts"
      get "echo_headers", to: "metrics#echo_headers"
      get "endpoints", to: "metrics#endpoints"
      get "diagnostics", to: "metrics#diagnostics"
      get "summary", to: "metrics#summary"
      get "priorities", to: "metrics#priorities"
      get "activity_stats", to: "metrics#activity_stats"
      get "storage_stats", to: "metrics#storage_stats"
      get "team_counts", to: "metrics#team_counts"
      get "webhook_stats", to: "metrics#webhook_stats"
      get "worklog_stats", to: "metrics#worklog_stats"
      get "comment_stats", to: "metrics#comment_stats"
      get "attachment_stats", to: "metrics#attachment_stats"
      get "subtask_stats", to: "metrics#subtask_stats"
      get "sprint_stats", to: "metrics#sprint_stats"
      get "label_stats", to: "metrics#label_stats"
      get "watcher_stats", to: "metrics#watcher_stats"
      get "activity_counts", to: "metrics#activity_counts"
      post "debug/echo", to: "debug#echo"
      post "auth/register", to: "auth#register"
      post "auth/login",    to: "auth#login"
      post "auth/refresh",  to: "auth#refresh"

      get "profile", to: "profile#show"
      patch "profile", to: "profile#update"
      patch "profile/password", to: "profile#update_password"
      get "search", to: "search#index"
      post "invitations/:token/accept", to: "team_invitations#accept"

      resources :bookmarks, only: [ :index, :create, :destroy ]

      resources :notifications, only: [ :index ] do
        collection do
          get :unread
          patch :mark_all_read
        end
        member do
          patch :mark_read
        end
      end

      namespace :admin do
        get "dashboard", to: "dashboard#index"
        resources :users, only: [ :index, :show, :destroy ] do
          member do
            patch :ban
            patch :unban
            patch :make_admin
          end
        end
      end

      resources :teams do
        resources :team_members, only: [ :index, :create, :update, :destroy ]
        resources :invitations, controller: "team_invitations", only: [ :index, :create, :destroy ]
        resources :projects do
          member do
            get :board
          end
          get :analytics, to: "project_analytics#show"
          get :export, to: "project_exports#show"
          resources :columns, only: [ :index, :create, :update, :destroy ]
          resources :labels, only: [ :index, :create, :update, :destroy ]
          resources :issue_templates, only: [ :index, :create, :update, :destroy ]
          resources :saved_filters, only: [ :index, :create, :update, :destroy ]
          resources :webhooks, only: [ :index, :create, :update, :destroy ]
          resources :sprints do
            member do
              patch :start
              patch :complete
            end
          end
          resources :issues do
            collection do
              post :bulk
            end
            member do
              patch :move
              post :clone
            end
            resources :comments, only: [ :index, :create, :destroy ] do
              resources :reactions, controller: "comment_reactions", only: [ :index, :create, :destroy ]
            end
            resources :attachments, only: [ :index, :create, :destroy ]
            resources :labels, controller: "issue_labels", only: [ :index, :create, :destroy ]
            resources :activities, only: [ :index ]
            resources :dependencies, controller: "issue_dependencies", only: [ :index, :create, :destroy ]
            resources :watchers, only: [ :index, :create ] do
              collection do
                delete :destroy
              end
            end
            resources :worklogs, only: [ :index, :create, :destroy ]
            resources :subtasks, only: [ :index, :create, :update, :destroy ] do
              member do
                patch :toggle
              end
            end
          end
        end
      end
    end
  end
end
