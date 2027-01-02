<p align="center">
  <img src="docs/assets/logo.svg" alt="BugTrackr Logo" width="640" />
</p>

<p align="center">
  <img src="https://img.shields.io/badge/Ruby_on_Rails-8.1-CC0000?style=flat&logo=rubyonrails&logoColor=white" alt="Rails 8.1" />
  <img src="https://img.shields.io/badge/PostgreSQL-15-4169E1?style=flat&logo=postgresql&logoColor=white" alt="PostgreSQL 15" />
  <img src="https://img.shields.io/badge/Redis-ActionCable-DC382D?style=flat&logo=redis&logoColor=white" alt="Redis" />
  <img src="https://img.shields.io/badge/OpenAPI-Swagger-85EA2D?style=flat&logo=swagger&logoColor=black" alt="Swagger" />
  <img src="https://img.shields.io/badge/License-MIT-22c55e?style=flat" alt="MIT License" />
</p>

BugTrackr is a full-stack issue tracking and Kanban project management platform with a multi-view Web Workspace, 35+ domain intelligence engines, real-time WebSocket board sync, email & webhook automation, and a JWT-authenticated REST API documented with OpenAPI/Swagger.

---

## System Design

<p align="center">
  <img src="docs/assets/system-architecture.svg" alt="BugTrackr System Design" width="960" />
</p>

> **System Design Tiers**: Presentation UI & API Clients, Edge Security & Auth Middleware (Rate Limiting, CSRF, JWT HS256, RBAC), Web & API v1 Routing, 300 Modular Domain Services, Asynchronous Job & Webhook Bus, Relational Database (23 tables) & Active Storage, and Automated Quality Gates.

### System Design Principles

- **Dual-Mode Authentication**: Stateful session cookies (`Web::BaseController`) for browser workspaces and stateless HS256 JWT bearer tokens (`ApplicationController#authenticate_user!`) for `/api/v1/*` consumers.
- **Role-Based Access Control (RBAC)**: Team-scoped endpoints enforce `owner`, `manager`, `developer`, and `viewer` permissions via `TeamAuthorizable`.
- **Isolated Domain Service Layer**: 300 single-responsibility service objects under `app/services/` encapsulate analytics, forecasting, security header builders, schema auditors, and developer utilities.
- **Event-Driven Async Bus**: Issue mutations broadcast real-time updates over Redis/ActionCable (`board_<project_id>`) and enqueue background jobs (`NotifyAssigneeJob`, `NotifyMentionsJob`, `DeliverWebhookJob`).
- **Storage & Quality Gates**: PostgreSQL (23 normalized tables) paired with Active Storage for attachments, guarded by automated test, lint, and static security scans.

### How a request moves through the app

1. **Web & API Authentication** — Web routes authenticate via `Web::BaseController` (`session[:user_id]`), while `/api/v1/*` endpoints check `Authorization: Bearer <token>` in `ApplicationController#authenticate_user!`, decode the JWT via `JsonWebToken`, and reject banned accounts with `403 Forbidden`.
2. **Role-Based Authorization** — Team-scoped endpoints run through `TeamAuthorizable`, verifying team membership and enforcing `owner`, `manager`, `developer`, or `viewer` permissions.
3. **Domain Service Layer** — Complex analytics, forecasting, triage, structured query parsing, SVG graph rendering, Markdown exports, and Atom syndication run in isolated service objects under `app/services/`.
4. **Live Board Sync & Async Jobs** — Issue mutations broadcast board updates to `board_<project_id>` over Redis/ActionCable and enqueue Solid Queue jobs (`NotifyAssigneeJob`, `NotifyMentionsJob`, `DeliverWebhookJob`) for in-app notifications, inline-styled emails via `NotificationMailer`, and HMAC-signed webhooks.

---

## Use Case Diagram

<p align="center">
  <img src="docs/assets/use-case-diagram.svg" alt="BugTrackr UML Use Case Diagram" width="960" />
</p>

---

## Entity Relationship Diagram

<p align="center">
  <img src="docs/assets/erd-chen.svg" alt="BugTrackr ERD in Chen Notation" width="960" />
</p>

### Database Schema Tables Diagram

<p align="center">
  <img src="docs/assets/erd-tables.svg" alt="BugTrackr Database Schema Tables" width="960" />
</p>

> **Chen ERD Modeling**: Includes Strong Entities (`users`, `teams`, `projects`, `sprints`, `issues`, `active_storage_blobs`), Weak Entities (double-bordered rectangles such as `columns`, `comments`, `subtasks`, `worklogs`, `activities`, `comment_reactions`, `team_members`, `team_invitations`, `issue_labels`, `issue_dependencies`, `issue_watchers`, `bookmarks`, `active_storage_attachments`), Identifying Relationships (double-bordered diamonds with total participation double lines), explicit `1:N` / `M:N` `(min,max)` cardinalities, plus derived and multivalued attributes.

- **Users & Teams**: A user can own multiple teams (`1:N`), join teams via `team_members` (`M:N` with `role`), and accept token-based `team_invitations`.
- **Workspace Hierarchy**: Teams own `projects`, which contain ordered `columns`, `sprints`, color `labels`, `issue_templates`, `saved_filters`, and `webhooks`.
- **Issues & Execution**: `issues` belong to a `column` and optional `sprint` and `assignee`, and link to `subtasks`, `worklogs`, `activities`, `comments`, `comment_reactions`, `issue_labels`, `issue_dependencies` (DAG with cycle check), `issue_watchers`, `bookmarks`, and polymorphic `notifications`.

---

## Database Tables

The schema below reflects [db/schema.rb](db/schema.rb) on PostgreSQL 15 (20 domain tables + 3 ActiveStorage tables = 23 tables total).

### Core Identity & Team Tables

#### `users`
| Column | Type | Constraints / Default | Notes |
|---|---|---|---|
| `id` | `bigint` | PK | Auto-incrementing primary key |
| `name` | `string` | Required in model | Display name |
| `email` | `string` | Unique index | Stored lowercased |
| `password_digest` | `string` | Required (`has_secure_password`) | Bcrypt hash |
| `admin` | `boolean` | `NOT NULL`, default `false` | Grants admin panel & `/api/v1/admin/*` access |
| `banned` | `boolean` | `NOT NULL`, default `false` | Blocks login and API requests |
| `created_at` / `updated_at` | `datetime` | `NOT NULL` | Timestamps |

#### `teams`
| Column | Type | Constraints / Default | Notes |
|---|---|---|---|
| `id` | `bigint` | PK | Primary key |
| `name` | `string` | `NOT NULL` | Team display name |
| `slug` | `string` | `NOT NULL`, unique index | Auto-generated URL-safe slug |
| `owner_id` | `bigint` | `NOT NULL`, FK -> `users.id`, indexed | Team creator/owner |
| `created_at` / `updated_at` | `datetime` | `NOT NULL` | Timestamps |

#### `team_members`
| Column | Type | Constraints / Default | Notes |
|---|---|---|---|
| `id` | `bigint` | PK | Primary key |
| `team_id` | `bigint` | `NOT NULL`, FK -> `teams.id`, indexed | Parent team |
| `user_id` | `bigint` | `NOT NULL`, FK -> `users.id`, indexed | Member user (unique per team) |
| `role` | `string` | Validated: `owner`, `manager`, `developer`, `viewer` | Controls team permissions |
| `created_at` / `updated_at` | `datetime` | `NOT NULL` | Timestamps |

#### `team_invitations`
| Column | Type | Constraints / Default | Notes |
|---|---|---|---|
| `id` | `bigint` | PK | Primary key |
| `team_id` | `bigint` | `NOT NULL`, FK -> `teams.id`, indexed | Target team |
| `invited_by_id` | `bigint` | `NOT NULL`, FK -> `users.id`, indexed | Inviting user |
| `email` | `string` | `NOT NULL` | Invited email (lowercased) |
| `role` | `string` | `NOT NULL`, default `developer` | Role granted upon acceptance |
| `token` | `string` | `NOT NULL`, unique index | Secure random invitation token |
| `expires_at` | `datetime` | `NOT NULL` | Default 7 days from creation |
| `accepted_at` | `datetime` | Nullable | Timestamp when accepted |
| `created_at` / `updated_at` | `datetime` | `NOT NULL` | Timestamps |

### Project & Board Configuration Tables

#### `projects`
| Column | Type | Constraints / Default | Notes |
|---|---|---|---|
| `id` | `bigint` | PK | Primary key |
| `team_id` | `bigint` | `NOT NULL`, FK -> `teams.id`, indexed | Owning team |
| `name` | `string` | Required in model | Project title |
| `description` | `text` | Nullable | Optional summary |
| `created_at` / `updated_at` | `datetime` | `NOT NULL` | Timestamps |

#### `columns`
| Column | Type | Constraints / Default | Notes |
|---|---|---|---|
| `id` | `bigint` | PK | Primary key |
| `project_id` | `bigint` | `NOT NULL`, FK -> `projects.id`, indexed | Parent project |
| `name` | `string` | Required in model | e.g., To Do, In Progress, Done |
| `position` | `integer` | Required in model | Board column ordering |
| `created_at` / `updated_at` | `datetime` | `NOT NULL` | Timestamps |

#### `sprints`
| Column | Type | Constraints / Default | Notes |
|---|---|---|---|
| `id` | `bigint` | PK | Primary key |
| `project_id` | `bigint` | `NOT NULL`, FK -> `projects.id`, indexed | Parent project |
| `name` | `string` | `NOT NULL` | Sprint title |
| `goal` | `text` | Nullable | Optional sprint objective |
| `status` | `string` | `NOT NULL`, default `planned` | `planned`, `active`, `completed` |
| `starts_at` / `ends_at` | `datetime` | Nullable | Validated `ends_at > starts_at` |
| `created_at` / `updated_at` | `datetime` | `NOT NULL` | Timestamps |

#### `labels` & `issue_labels`
| Table | Columns | Constraints / Notes |
|---|---|---|
| `labels` | `id`, `project_id` (FK), `name`, `color` (default `#64748b`), timestamps | Unique `[project_id, name]`; hex color validated (`#RRGGBB`) |
| `issue_labels` | `id`, `issue_id` (FK), `label_id` (FK), timestamps | Unique `[issue_id, label_id]`; enforces same-project scope |

#### `issue_templates`
| Column | Type | Constraints / Default | Notes |
|---|---|---|---|
| `id` | `bigint` | PK | Primary key |
| `project_id` | `bigint` | `NOT NULL`, FK -> `projects.id`, indexed | Parent project |
| `name` | `string` | `NOT NULL`, unique `[project_id, name]` | Template name |
| `title_prefix` | `string` | Nullable | e.g., `[BUG] ` |
| `description_template` | `text` | Nullable | Pre-filled Markdown body |
| `default_priority` | `string` | Default `medium` | Pre-selected priority |
| `created_at` / `updated_at` | `datetime` | `NOT NULL` | Timestamps |

#### `saved_filters`
| Column | Type | Constraints / Default | Notes |
|---|---|---|---|
| `id` | `bigint` | PK | Primary key |
| `project_id` | `bigint` | `NOT NULL`, FK -> `projects.id`, indexed | Parent project |
| `user_id` | `bigint` | `NOT NULL`, FK -> `users.id`, indexed | Creator |
| `name` | `string` | `NOT NULL` | Saved view name |
| `query_params` | `jsonb` | `NOT NULL`, default `{}` | Filter & sort parameters |
| `shared` | `boolean` | `NOT NULL`, default `false` | Team-shared vs. private |
| `created_at` / `updated_at` | `datetime` | `NOT NULL` | Timestamps |

#### `webhooks`
| Column | Type | Constraints / Default | Notes |
|---|---|---|---|
| `id` | `bigint` | PK | Primary key |
| `project_id` | `bigint` | `NOT NULL`, FK -> `projects.id`, indexed | Parent project |
| `url` | `string` | `NOT NULL` | Target HTTPS/HTTP endpoint |
| `secret` | `string` | `NOT NULL` | HMAC-SHA256 signing key (`X-BugTrackr-Signature`) |
| `events` | `string[]` | `NOT NULL`, default `[]` | Subscribed event names |
| `active` | `boolean` | `NOT NULL`, default `true` | Pause/resume toggle |
| `created_at` / `updated_at` | `datetime` | `NOT NULL` | Timestamps |

### Issues, Collaboration & Audit Tables

#### `issues`
| Column | Type | Constraints / Default | Notes |
|---|---|---|---|
| `id` | `bigint` | PK | Primary key |
| `column_id` | `bigint` | `NOT NULL`, FK -> `columns.id`, indexed | Current Kanban column |
| `sprint_id` | `bigint` | Nullable, FK -> `sprints.id`, indexed | Optional sprint assignment |
| `assignee_id` | `integer` | Nullable, references `users.id` | Optional assigned team member |
| `title` | `string` | Required in model | Issue title |
| `description` | `text` | Nullable | Detailed notes or spec |
| `priority` | `string` | Validated: `low`, `medium`, `high`, `critical` | Priority tier |
| `due_date` | `datetime` | Nullable | Optional target deadline |
| `created_at` / `updated_at` | `datetime` | `NOT NULL` | Timestamps |

#### `subtasks`
| Column | Type | Constraints / Default | Notes |
|---|---|---|---|
| `id` | `bigint` | PK | Primary key |
| `issue_id` | `bigint` | `NOT NULL`, FK -> `issues.id`, indexed | Parent issue |
| `title` | `string` | `NOT NULL` | Checklist item label |
| `completed` | `boolean` | `NOT NULL`, default `false` | Completion state |
| `position` | `integer` | `NOT NULL`, default `1` | Ordered checklist position |
| `created_at` / `updated_at` | `datetime` | `NOT NULL` | Timestamps |

#### `worklogs`
| Column | Type | Constraints / Default | Notes |
|---|---|---|---|
| `id` | `bigint` | PK | Primary key |
| `issue_id` | `bigint` | `NOT NULL`, FK -> `issues.id`, indexed | Parent issue |
| `user_id` | `bigint` | `NOT NULL`, FK -> `users.id`, indexed | Time logger |
| `minutes` | `integer` | `NOT NULL` | Positive integer minutes |
| `note` | `text` | Nullable | Optional work summary |
| `logged_at` | `datetime` | `NOT NULL` | Effective log timestamp |
| `created_at` / `updated_at` | `datetime` | `NOT NULL` | Timestamps |

#### `activities`
| Column | Type | Constraints / Default | Notes |
|---|---|---|---|
| `id` | `bigint` | PK | Primary key |
| `issue_id` | `bigint` | `NOT NULL`, FK -> `issues.id`, indexed | Target issue |
| `user_id` | `bigint` | `NOT NULL`, FK -> `users.id`, indexed | Acting user |
| `action` | `string` | `NOT NULL` | `created`, `updated`, `moved`, `assigned`, `commented`, `labeled`, `unlabeled` |
| `metadata` | `jsonb` | `NOT NULL`, default `{}` | Diff/context payload |
| `created_at` / `updated_at` | `datetime` | `NOT NULL` | Timestamps |

#### `comments` & `comment_reactions`
| Table | Columns | Constraints / Notes |
|---|---|---|
| `comments` | `id`, `issue_id` (FK), `user_id` (FK), `body` (`text`), timestamps | Supports `@mention` parsing and `[DECISION]` ADR tagging |
| `comment_reactions` | `id`, `comment_id` (FK), `user_id` (FK), `emoji`, timestamps | Unique `[comment_id, user_id, emoji]` |

#### `issue_dependencies`, `issue_watchers`, `bookmarks` & `notifications`
| Table | Key Columns | Constraints / Notes |
|---|---|---|
| `issue_dependencies` | `issue_id`, `blocker_id` | Unique pair, no self-blocking, BFS cycle detection |
| `issue_watchers` | `issue_id`, `user_id` | Unique `[issue_id, user_id]` subscription |
| `bookmarks` | `user_id`, `issue_id` | Unique `[user_id, issue_id]` personal bookmark |
| `notifications` | `user_id`, `notifiable_type`, `notifiable_id`, `read_at` | Polymorphic alerts (`Issue`, `Comment`) |

### ActiveStorage Tables (Avatars & Attachments)
User avatars (`User#avatar`, max 5MB) and issue attachments (`Issue#attachments`, max 10MB) use ActiveStorage tables:
- `active_storage_blobs` — stores `key` (unique), `filename`, `content_type`, `byte_size`, `checksum`, `service_name`
- `active_storage_attachments` — polymorphic join (`record_type`, `record_id`, `name`, `blob_id`) with unique index
- `active_storage_variant_records` — stores image variants (`blob_id`, `variation_digest`)

---

## Role-Based Permissions

Permissions are scoped per team through `TeamAuthorizable`:

| Role | What they can do |
|---|---|
| `owner` | Full control: update/delete the team, manage all roles, manage projects, columns, issues, comments, and attachments |
| `manager` | Create/update/delete projects and columns, delete issues, moderate comments, and manage non-owner team members |
| `developer` | Create, edit, and move issues; post comments; upload and delete attachments |
| `viewer` | Read-only access to teams, projects, boards, issues, comments, and attachments |

---

## Web Workspace & Intelligence Platform

Open **`http://localhost:3000/`** for the full-stack Web Workspace:
- **Core Planning**: Kanban Board (`/board`) with drag-and-drop and compact/detailed cards, Swimlanes (`/swimlanes`), Backlog Grooming (`/backlog`), Spreadsheet Grid Batch Editor (`/grid_edit`), Due-Date Calendar (`/calendar` + `.ics` export), Gantt Schedule & Collision Detector (`/gantt`), Sprints (`/sprints`), Capacity Planner (`/planner`), and Sprint Auto-Composer (`/sprint_composer`).
- **Engineering Intelligence**: Delivery Forecast (`/forecast`), Project Completion ETA (`/completion_eta`), Velocity Forecast Band (`/velocity_band`), Velocity Moving Average (`/moving_avg`), Velocity Consistency (`/velocity_consistency`), Project Momentum Delta (`/momentum`), Weekday Throughput (`/weekday_throughput`), Sprint Commitment Ratio (`/commitment_ratio`), Scope Stability Score (`/scope_stability`), Burndown Health Grade (`/burndown_grade`), Carryover Risk Predictor (`/carryover_risk`), Carryover Trend (`/carryover_trend`), Sprint Goal Summary (`/sprint_summary`), Sprint Start Readiness (`/sprint_readiness`), Unassigned Sprint Scope (`/unassigned_scope`), Milestone Snapshot (`/milestone_snapshot`), Due Date Adherence (`/due_adherence`), Sprint Burndown (`/burndown`), Cumulative Flow (`/cfd`), Cycle-Time Percentiles (`/cycle_time`), Delivery Pulse (`/delivery_pulse`), Activity Pulse Summary (`/activity_pulse`), Member Activity Balance (`/member_activity`), Idle Member Radar (`/idle_members`), Comment Leaderboard (`/comment_leaders`), Worklog Burn Analyzer (`/worklog_burn`), Due Date Crunch Radar (`/crunch_radar`), Contributor Matrix (`/contributor_matrix`), Priority Capacity Heatmap (`/capacity_heatmap`), Workload Fairness Gauge (`/fairness_gauge`), Workload Overload Alerts (`/load_alerts`), High-Priority Alerts (`/high_alerts`), Issue Aging Buckets (`/aging_buckets`), Column Bottleneck Finder (`/column_bottleneck`), Priority Flow Alignment (`/flow_alignment`), Issue Churn Audit (`/issue_churn`), Mention Tracker (`/mention_tracker`), OKR Objectives (`/okrs`), Sprint Health (`/sprint_health`), Sprint Diff (`/sprint_diff`), Scope Creep Tracker (`/scope_creep`), Milestone Summary (`/milestone_summary`), Visual Dependency Graph (`/dependency_graph`), Blocker Impact Audit (`/blocker_audit`), Blocker Chain Depth (`/chain_depth`), Critical Path (`/critical_path`), Board Hygiene Scanner (`/hygiene`), Duplicate Issue Finder (`/duplicate_finder`), Discussion Hotspots (`/hotspots`), After-Hours Burn Monitor (`/after_hours`), Load Balance Index (`/load_balance`), Priority Skew Audit (`/priority_skew`), Knowledge Silo Detector (`/silo_detector`), Label Taxonomy Audit (`/label_audit`), Label Naming Audit (`/label_naming`), Label Contrast Audit (`/label_contrast`), Label Color Palette (`/label_palette`), Label Co-Occurrence (`/label_pairs`), Label Priority Heatmap (`/label_heatmap`), Backlog Grooming Inspector (`/grooming`), Acceptance Criteria Audit (`/acceptance_audit`), Spec Clarity Audit (`/spec_clarity`), Description Word Audit (`/word_count_audit`), Empty Checklist Audit (`/empty_checklists`), Subtask Bottlenecks (`/subtask_bottlenecks`), Subtask Progress Tracker (`/subtask_progress`), Template Adoption Audit (`/template_audit`), Template Prefix Coverage (`/prefix_coverage`), Saved Filter Audit (`/filter_audit`), Team Access Matrix (`/access_matrix`), Watcher Engagement Audit (`/watcher_audit`), Webhook Health Check (`/webhook_health`), Workspace Config Health (`/config_health`), Workspace Milestones & Badges (`/repo_badges`), Storage Quota Audit (`/storage_audit`), Project Health Scorecard (`/scorecard`), Project Risk Register (`/risks`), Project Benchmarks (`/benchmarks`), Stale Sprint Detector (`/stale_sprints`), Orphaned Subtask Sweeper (`/orphan_subtasks`), Priority Drift Monitor (`/priority_drift`), Comment Density & Silent Urgent (`/comment_ratio`), Sprint Velocity Forecast (`/velocity_forecast`), Balanced Unassigned Assigner (`/auto_assign_unassigned`), Due Date Cluster Map (`/due_clusters`), Project Quick Digest (`/quick_digest`), Backlog Staleness Age (`/backlog_age`), Sprint Scope Churn (`/sprint_churn`), Checklist Completion Rate (`/checklist_completion`), Top Commenters Radar (`/top_commenters`), Unlinked Blocker Guard (`/unlinked_blockers`), Zero-Worklog Active Issues (`/zero_worklog`), Critical Escalation Queue (`/critical_escalation`), Sprint Retrospective Export (`/retro_export`), Board Quick-Filter Pills & Column Quick-Add (`/board`), Issue Self-Assign, Quick Priority Stepper, Quick Due-Date Shortcuts, Quick Stage Stepper, Canned Replies, Quick Worklog Presets, Batch Subtasks, Related Issues & JSON Export (`/issues/:id`), Global Search CSV Export (`/search/export_csv`), Bookmarks Filter & Markdown Export (`/bookmarks`), Calendar Day Quick-Add (`/calendar`), Notification Delete (`/notifications`), Sidebar Issue `#ID` Jump, My Tasks Sort, Complete & Markdown Export (`/my_tasks`), Labels Studio Search, Unused Filter & Purge (`/labels`), Sprints Status Tabs, Date Pickers & Delete (`/sprints`), Templates Clone & JSON Export (`/templates`), Issues List Unassigned Filter & CSV Export (`/issues_list`), Team Search, Roster CSV Export & Invitation Revoke (`/team`), Webhooks Secret Rotation & Pause/Resume All (`/webhooks`), Settings Quick Column Creator (`/settings`), Sprint Detail Edit & Markdown Export (`/sprints/:id`), Time Reports Date/Member Filter & Markdown Export (`/time_reports`), Triage Priority Filter & Team Member Assign (`/triage`), Watchlist Search, Priority Filter & Markdown Export (`/watchlist`), Heatmap CSV Export (`/heatmap/export_csv`), Activity Feed Search & CSV Export (`/activity`), Deadline Radar Bucket Filters (`/deadlines`), Saved Views Clone (`/saved_views`), Issue One-Click Mark Done (`/issues/:id`), Completed Archive Markdown Export (`/completed/export_md`), Status Live Health JSON (`/status.json`), Profile Worklogs CSV & JWT Token Generator (`/profile`), Focus Mode Switcher & Quick Notes (`/focus`), API Docs Method Filter & Postman Export (`/docs`), Changelog Search (`/changelog`), Board Summary Strip (`/board`), Help Center Search (`/help`), Directory Search & CSV Export (`/directory`), Mentions Filter & Markdown Export (`/mentions`), Velocity Status Filter & CSV Export (`/velocity`), Status Report Markdown Export (`/status_report/export_md`), Issue Git Branch & Commit Helper (`/issues/:id`), Webhook HMAC Signature Verifier (`/webhooks`), API v1 Health Probe (`/api/v1/health`), Schema Health Inspector (`/schema_inspector`), Security Posture Audit (`/security_audit`), Background Queue Inspector (`/queue_inspector`), Admin User Search (`/admin`), API v1 Debug Echo (`POST /api/v1/debug/echo`), Webhook Payload Simulator (`/webhooks`), Routes & Endpoints Explorer (`/routes_explorer`), Runtime Diagnostics (`/runtime_info`), Data Integrity Checker (`/integrity_check`), Security Headers Inspector (`/headers_inspector`), MIT License (`LICENSE`), API v1 Metrics Endpoint (`GET /api/v1/metrics`), Cache & Session Inspector (`/cache_inspector`), ActiveStorage Usage Inspector (`/storage_inspector`), JWT Token Decoder (`/jwt_inspector`), Dependency Graph DOT Export (`/dependency_graph/export_dot`), Technical & Ops Dossier (`/tech_dossier`), DB Query Benchmark (`/db_benchmark`), Crypto & Token Diagnostics (`/crypto_check`), Environment Readiness Checklist (`/env_checklist`), OpenAPI Spec Summary (`/openapi_summary`), Prometheus Metrics (`GET /api/v1/metrics.prom`), XML Sitemap (`GET /sitemap.xml`), `security.txt` (`GET /.well-known/security.txt`), and Issue cURL PATCH Snippet (`/issues/:id`), Webhook Signature Playground (`/webhook_playground`), SLA Breach Scanner (`/sla_breach_scan`), Database Table Statistics (`/db_table_stats`), JSON Payload Validator (`/json_validator`), Password Entropy Estimator (`/password_audit`), `robots.txt` (`GET /robots.txt`), OpenAPI JSON (`GET /api/v1/openapi.json`), and Issue Metadata JSON (`/issues/:id`), Regex Pattern Tester (`/regex_tester`), Base64 & URL Encoder (`/encoding_tool`), UUID & API Key Generator (`/id_generator`), DB Index & Foreign Key Auditor (`/db_index_audit`), Cron Schedule Explainer (`/cron_helper`), `humans.txt` (`GET /humans.txt`), API Ping (`GET /api/v1/ping`), and Issue Markdown Link (`/issues/:id`), Hash & Checksum Generator (`/hash_tool`), HTTP Status Code Reference (`/http_codes`), Timestamp & Epoch Converter (`/epoch_tool`), URL & Query String Parser (`/url_inspector`), Color Contrast & WCAG Checker (`/contrast_check`), Web Manifest (`GET /manifest.webmanifest`), API Version (`GET /api/v1/version`), and Issue Plain Summary (`/issues/:id`), CIDR & IP Subnet Calculator (`/subnet_calc`), CSV to JSON Converter (`/csv_json_tool`), Text & Payload Diff Checker (`/diff_tool`), MIME Type & Extension Lookup (`/mime_lookup`), Slug & Branch Name Generator (`/slug_tool`), Well-Known Health (`GET /.well-known/health`), API Readiness (`GET /api/v1/ready`), and Issue PR Title Helper (`/issues/:id`), SQL EXPLAIN Plan Inspector (`/query_explain`), Markdown to HTML Previewer (`/markdown_preview`), YAML to JSON Converter (`/yaml_json_tool`), Email Address Linter (`/email_lint`), SemVer Bump Calculator (`/semver_tool`), Well-Known Change Password (`GET /.well-known/change-password`), API Stats (`GET /api/v1/stats`), and Issue Git Checkout & Push Helper (`/issues/:id`), HTTP Security & CORS Header Generator (`/cors_headers`), JWT Payload Builder & Signer (`/jwt_builder`), JSON to YAML Converter (`/json_yaml_tool`), Unicode Codepoint Inspector (`/char_inspector`), Database Schema DDL Exporter (`/schema_ddl`), `ads.txt` (`GET /ads.txt`), API Uptime (`GET /api/v1/uptime`), and Issue cURL GET Snippet (`/issues/:id`), Rate Limit & Quota Estimator (`/rate_calc`), Database Migration History (`/migrations_view`), JSON Key Flattener (`/json_flatten`), Key Fingerprint Formatter (`/key_fingerprint`), XML Payload Validator (`/xml_validator`), Healthz Probe (`GET /healthz`), API Limits (`GET /api/v1/limits`), and Issue cURL DELETE Snippet (`/issues/:id`), Basic Auth Header Builder (`/basic_auth_tool`), DB Connection Pool Inspector (`/pool_inspector`), Markdown Table Generator (`/md_table_tool`), Hex / RGB / HSL Color Converter (`/color_converter`), JWT Claims & Expiry Simulator (`/jwt_claims`), Livez Probe (`GET /livez`), API Schema (`GET /api/v1/schema`), and Issue Webhook Sample JSON (`/issues/:id`), HTTP Query String Builder (`/query_builder`), Environment Secret Redactor (`/env_redactor`), JSON Array Deduplicator (`/json_dedupe`), IPv4 / IPv6 Address Classifier (`/ip_classifier`), Log Severity Analyzer (`/log_analyzer`), Readyz Probe (`GET /readyz`), API Counts (`GET /api/v1/counts`), and Issue Git Switch Command (`/issues/:id`), HTTP cURL Command Builder (`/curl_builder`), Table Column & Default Inspector (`/column_defaults`), JSON Key Sorter & Canonicalizer (`/json_canonical`), Text Metrics & Reading Time (`/text_metrics`), Connection String (DSN) Parser (`/dsn_parser`), Status Text (`GET /status.txt`), API Echo Headers (`GET /api/v1/echo_headers`), and Issue Patch Payload (`/issues/:id`), User-Agent & Client Parser (`/ua_inspector`), Database Index Catalog (`/index_list`), JSON to CSV Converter (`/json_csv_tool`), UUID Version & Variant Inspector (`/uuid_inspector`), Markdown Outline Extractor (`/md_outline`), Ping Text (`GET /ping.txt`), API Endpoints Catalog (`GET /api/v1/endpoints`), and Issue Git Rebase Command (`/issues/:id`), HTTP Cache-Control Builder (`/cache_header_tool`), Database Foreign Key Map (`/fk_map`), JSON Schema Type Inferrer (`/json_schema_infer`), Hex & Binary Bitwise Inspector (`/bitwise_tool`), SLA Business-Hours Estimator (`/sla_hours_tool`), Server Time (`GET /time.json`), API Diagnostics (`GET /api/v1/diagnostics`), and Issue Git Tag Command (`/issues/:id`), Subsystem Latency Benchmarker (`/endpoint_bench`), CSV Column Profiler (`/csv_profiler`), JSON Object Diff Calculator (`/json_diff_tool`), Policy Token Generator (`/token_policy_gen`), Duration & Interval Calculator (`/duration_calc`), Version JSON (`GET /version.json`), API Summary (`GET /api/v1/summary`), and Issue Git Merge Command (`/issues/:id`), Retry Backoff Simulator (`/backoff_sim`), Database Row Snapshot (`/table_snapshot`), JSON Array Field Plucker (`/json_pluck`), Data-URI Base64 Encoder (`/data_uri_tool`), SQL WHERE IN Formatter (`/sql_in_tool`), Info JSON (`GET /info.json`), API Priorities (`GET /api/v1/priorities`), and Issue Git Cleanup Command (`/issues/:id`), HMAC Multi-Algo Signer (`/hmac_tool`), Primary Key Inspector (`/pk_inspector`), JSON Null & Empty Auditor (`/json_null_audit`), Regex Escape & Literalizer (`/regex_escape`), ISO Week & Quarter Calc (`/calendar_calc`), Heartbeat JSON (`GET /heartbeat.json`), API Activity Stats (`GET /api/v1/activity_stats`), and Issue Git Force-Lease Push (`/issues/:id`), Pagination Link Header Builder (`/link_header_tool`), Column Type Distribution (`/type_dist`), JSON Array Group-By Counter (`/json_groupby`), Batch Unique Slug Generator (`/slug_batch_tool`), Color Shade & Tint Generator (`/color_shades`), Ok Text (`GET /ok.txt`), API Storage Stats (`GET /api/v1/storage_stats`), and Issue Git Log Oneline (`/issues/:id`), Content-Security-Policy Builder (`/csp_builder`), Nullable Columns Auditor (`/nullable_audit`), JSON Minifier (`/json_minify`), URL Path Segment Splitter (`/path_splitter`), Millisecond Stopwatch Diff (`/ms_diff_tool`), Ready JSON (`GET /ready.json`), API Team Counts (`GET /api/v1/team_counts`), and Issue Git Diff Stat (`/issues/:id`), HSTS Header Builder (`/hsts_builder`), Timestamp Columns Auditor (`/timestamp_audit`), JSON Array Sorter (`/json_sort_tool`), URL Domain Extractor (`/domain_parser`), Prefixed ID Batch Generator (`/uuid_batch_tool`), Alive JSON (`GET /alive.json`), API Webhook Stats (`GET /api/v1/webhook_stats`), and Issue Git Stash Save (`/issues/:id`), plus Referrer & Permissions Policy Builder (`/referrer_policy_tool`), Table Naming Auditor (`/table_naming_audit`), JSON Key Remapper (`/json_remap`), Markdown Stats Analyzer (`/md_stats`), Month Bounds Calculator (`/month_bounds`), Status Up JSON (`/status/up.json`), API Worklog Stats (`/api/v1/worklog_stats`), and Issue Git Stash Pop (`/issues/:id`), plus CSP Header Builder (`/csp_header_tool`), Foreign Key Auditor (`/foreign_key_audit`), JSON Depth Analyzer (`/json_depth_tool`), Slugify Batch Tool (`/slugify_batch`), Quarter Bounds Calculator (`/quarter_bounds`), Status Ready JSON (`/status/ready.json`), API Comment Stats (`/api/v1/comment_stats`), and Issue Git Checkout New (`/issues/:id`), plus CORS Header Builder (`/cors_header_tool`), Primary Key Auditor (`/primary_key_audit`), YAML Syntax Validator (`/yaml_validator`), Base64 Codec Tool (`/base64_tool`), ISO Week Number Calculator (`/week_number_tool`), Status Health JSON (`/status/health.json`), API Attachment Stats (`/api/v1/attachment_stats`), and Issue Git Log Oneline (`/issues/:id`), plus Cache-Control Header Builder (`/cache_control_tool`), Column Nullability Auditor (`/nullability_audit`), Hex Color Converter (`/hex_color_tool`), Word Frequency Analyzer (`/word_frequency_tool`), Leap Year Checker (`/leap_year_tool`), Status Ping JSON (`/status/ping.json`), API Subtask Stats (`/api/v1/subtask_stats`), and Issue Git Diff Stat (`/issues/:id`), plus Browser Isolation Header Tool (`/nosniff_header_tool`), Index Coverage Auditor (`/index_coverage_audit`), URL Query String Parser (`/query_string_tool`), Line Ending Normalizer (`/line_ending_tool`), Epoch Duration Formatter (`/epoch_duration_tool`), Status Info JSON (`/status/info.json`), API Sprint Stats (`/api/v1/sprint_stats`), and Issue Git Show Stat (`/issues/:id`), plus robots.txt Generator (`/robots_txt_tool`), Schema Version Checker (`/schema_version_audit`), CSV Header Inspector (`/csv_header_tool`), Text Case Converter (`/text_case_tool`), Timezone Offset Checker (`/timezone_offset_tool`), Status Version JSON (`/status/version.json`), API Label Stats (`/api/v1/label_stats`), and Issue Git Branch Current (`/issues/:id`), plus Sitemap XML Generator (`/sitemap_xml_tool`), Table Row Estimator (`/table_row_audit`), Regex Tester Tool (`/regex_tester_tool`), Hash Digest Generator (`/hash_digest_tool`), IPv4 CIDR Range Calculator (`/cidr_range_tool`), Status Metrics JSON (`/status/metrics.json`), API Watcher Stats (`/api/v1/watcher_stats`), and Issue Git Remote Origin (`/issues/:id`).
- **Automation & Operations**: Smart Auto-Triage (`/auto_triage`), Unassigned Urgent Queue (`/unassigned_urgent`), Orphaned Work Finder (`/orphan_finder`), Bulk Priority Tagger (`/bulk_priority`), Quick Priority Escalator (`/quick_escalate`), Blocker Auto-Escalator (`/blocker_escalate`), Bulk Priority Downgrader (`/bulk_downgrade`), Bulk Due-Date Setter (`/bulk_due_date`), Bulk Label Assigner (`/bulk_label`), Unlabeled Issue Sweep (`/unlabeled_sweep`), Bulk Issue Sweep & Archive (`/bulk_archive`), Companion Issue Splitter (`/issue_splitter`), Quick Issue Duplicator (`/quick_clone`), Quick Sprint Seeder (`/sprint_seeder`), Sprint Backlog Puller (`/sprint_pull`), Sprint Control Board (`/sprint_control`), Workload Rebalancer (`/rebalance`), SLA & Escalation Monitor (`/sla_monitor`), Comment Response SLA (`/response_sla`), Escalation Radar (`/escalation_radar`), Overdue Escalation Digest (`/overdue_digest`), Capacity & Velocity Planner (`/capacity`), Sprint Rollover Planner (`/sprint_rollover`), Dormant Issue Detector (`/dormant_issues`), Deployment Window Guard (`/deploy_guard`), Weekend Release Risk Check (`/weekend_risk`), Contributor Shoutouts (`/kudos`), Critical Incident War Room (`/incidents`), Engineering Playbooks (`/playbooks`), Recurring Rituals (`/recurring`), Retro Action Tracker (`/retro_actions`), Structured Query Console (`/query`), Decision Log ADR Hub (`/decisions`), Unanswered Questions Radar (`/questions`), Executive Summary Card (`/exec_summary`), Health Trend Brief (`/health_brief`), Governance Summary Export (`/governance_export`), Readiness Packet Export (`/readiness_export`), Blocker Report Export (`/blocker_export`), Activity Timeline Export (`/activity_export`), JSON Backup Exporter (`/json_backup`), Email Notification Studio (`/emails`), Atom Syndication Feeds (`/feeds` + `/feeds/project.atom`), and Workspace Audit Log (`/audit_log`).
- **Personal & Executive Exports**: Daily Focus Planner (`/daily_planner`), Focus Mode (`/focus`), Personal 1:1 Impact Review (`/my_review`), Stakeholder & Client Brief (`/stakeholder_brief`), Release Readiness Gate (`/release_gate`), Changelog Builder (`/changelog_builder`), Project Dossier (`/dossier`), Markdown Checklist Importer (`/markdown_import`), API Token & cURL Builder (`/api_console`), Onboarding Checklist (`/onboarding`), and Workspace Cleanup Assistant (`/cleanup`).

---

## API Endpoints

All REST routes are mounted under `/api/v1`. Interactive OpenAPI docs are available at `GET /api-docs` and `GET /docs`.

### Authentication
| Method | Path | Description |
|---|---|---|
| `POST` | `/api/v1/auth/register` | Create an account and receive a JWT |
| `POST` | `/api/v1/auth/login` | Sign in with email & password (blocks banned accounts) |
| `POST` | `/api/v1/auth/refresh` | Issue a fresh JWT for the signed-in user |

### Teams, Projects & Kanban Board
| Method | Path | Description |
|---|---|---|
| `GET` / `POST` | `/api/v1/teams` | List your teams or create a new team |
| `GET` / `PATCH` / `DELETE` | `/api/v1/teams/:id` | View, rename, or delete a team (`owner` for mutations) |
| `GET` / `POST` | `/api/v1/teams/:team_id/team_members` | List or invite team members |
| `PATCH` / `DELETE` | `/api/v1/teams/:team_id/team_members/:id` | Change role or remove a member |
| `GET` / `POST` | `/api/v1/teams/:team_id/projects` | List or create projects |
| `GET` | `/api/v1/teams/:team_id/projects/:id/board` | Fetch columns and their issues for a Kanban board |
| `GET` / `POST` / `PATCH` / `DELETE` | `/api/v1/teams/:team_id/projects/:project_id/columns` | Manage board columns |

### Issues, Sprints, Labels, Analytics & Exports
| Method | Path | Description |
|---|---|---|
| `GET` / `POST` | `/api/v1/teams/:team_id/projects/:project_id/issues` | Search/filter issues (`q[...]`) or create an issue |
| `GET` / `PATCH` / `DELETE` | `/api/v1/teams/:team_id/projects/:project_id/issues/:id` | View, update, or delete an issue |
| `PATCH` | `/api/v1/teams/:team_id/projects/:project_id/issues/:id/move` | Move an issue to another column |
| `POST` | `/api/v1/teams/:team_id/projects/:project_id/issues/:id/clone` | Clone an issue with its labels and reset subtasks |
| `POST` | `/api/v1/teams/:team_id/projects/:project_id/issues/bulk` | Bulk update column, priority, assignee, or sprint across issues |
| `GET` / `POST` / `DELETE` | `/api/v1/teams/:team_id/projects/:project_id/issues/:issue_id/comments` | List, add (with `@mention` alerts), or delete comments |
| `GET` / `POST` / `DELETE` | `/api/v1/teams/:team_id/projects/:project_id/issues/:issue_id/attachments` | List, upload, or delete file attachments |
| `GET` / `POST` / `PATCH` / `DELETE` | `/api/v1/teams/:team_id/projects/:project_id/labels` | Manage project color-coded labels |
| `GET` / `POST` / `DELETE` | `/api/v1/teams/:team_id/projects/:project_id/issues/:issue_id/labels` | List, apply, or remove labels on an issue |
| `GET` | `/api/v1/teams/:team_id/projects/:project_id/issues/:issue_id/activities` | Fetch chronological issue audit history |
| `GET` / `POST` / `DELETE` | `/api/v1/teams/:team_id/projects/:project_id/issues/:issue_id/dependencies` | List, link, or unlink blocking issues (cycle-checked) |
| `GET` / `POST` / `PATCH` / `DELETE` | `/api/v1/teams/:team_id/projects/:project_id/sprints` | Manage project sprints and inspect progress |
| `PATCH` | `/api/v1/teams/:team_id/projects/:project_id/sprints/:id/start` \| `complete` | Transition a sprint to `active` or `completed` |
| `GET` / `POST` / `DELETE` | `/api/v1/teams/:team_id/projects/:project_id/issues/:issue_id/watchers` | Watch, unwatch, or list subscribers on an issue |
| `GET` / `POST` / `DELETE` | `/api/v1/teams/:team_id/projects/:project_id/issues/:issue_id/worklogs` | Log time (`minutes`, `note`) and view total hours |
| `GET` / `POST` / `PATCH` / `DELETE` | `/api/v1/teams/:team_id/projects/:project_id/webhooks` | Configure outgoing HMAC-signed project webhooks |
| `GET` | `/api/v1/teams/:team_id/projects/:project_id/analytics` | Project metrics (overdue, unassigned, logged time, breakdowns) |
| `GET` | `/api/v1/teams/:team_id/projects/:project_id/export` | Export all project issues as JSON or CSV (`?export_format=csv`) |
| `GET` / `POST` / `PATCH` / `DELETE` | `/api/v1/teams/:team_id/projects/:project_id/issues/:issue_id/subtasks` | Manage checklist subtasks (`PATCH .../toggle`) |
| `GET` / `POST` / `PATCH` / `DELETE` | `/api/v1/teams/:team_id/projects/:project_id/issue_templates` | Reusable project issue templates |
| `GET` / `POST` / `DELETE` | `/api/v1/teams/:team_id/projects/:project_id/issues/:issue_id/comments/:comment_id/reactions` | Emoji reactions (`thumbs_up`, `rocket`, `eyes`, `heart`, `tada`, `thumbs_down`) |
| `GET` / `POST` / `PATCH` / `DELETE` | `/api/v1/teams/:team_id/projects/:project_id/saved_filters` | Private & shared project filter presets |
| `GET` / `POST` / `DELETE` | `/api/v1/bookmarks` | Personal bookmarked issues across accessible teams |
| `GET` / `PATCH` | `/api/v1/profile` & `/api/v1/profile/password` | Manage user profile and change password |
| `GET` | `/api/v1/search?q=...` | Global cross-project search (projects, issues, comments) |
| `GET` / `POST` / `DELETE` | `/api/v1/teams/:team_id/invitations` & `POST /api/v1/invitations/:token/accept` | Token-based team invite links |

### Notifications & Admin
| Method | Path | Description |
|---|---|---|
| `GET` | `/api/v1/notifications` | List recent notifications |
| `GET` | `/api/v1/notifications/unread` | List unread notifications |
| `PATCH` | `/api/v1/notifications/:id/mark_read` | Mark a notification as read |
| `PATCH` | `/api/v1/notifications/mark_all_read` | Mark all unread notifications as read |
| `GET` | `/api/v1/admin/dashboard` | System & usage statistics (admin only) |
| `GET` / `DELETE` | `/api/v1/admin/users` | List, inspect, or delete users (admin only) |
| `PATCH` | `/api/v1/admin/users/:id/ban` \| `unban` \| `make_admin` | Moderate user accounts (admin only) |

---

## Getting Started

### Option A: Docker Compose (fastest)

```bash
git clone https://github.com/Mazennaji/bugtrackr-rails.git
cd bugtrackr-rails
docker compose up --build
```

This brings up PostgreSQL 15, Redis 7, the web & API server on `http://localhost:3000`, and the Solid Queue worker.

### Option B: Local Setup

1. Install gems:
   ```bash
   bundle install
   ```
2. Configure environment variables in `.env`:
   ```env
   DB_HOST=localhost
   DB_USERNAME=postgres
   DB_PASSWORD=password
   REDIS_URL=redis://localhost:6379/1
   JWT_SECRET=replace_with_a_long_random_secret
   ```
3. Prepare the database and start the server:
   ```bash
   bin/rails db:prepare
   bin/rails server
   ```
4. In a separate terminal, start the background job worker:
   ```bash
   bundle exec rails solid_queue:start
   ```

---

## Running Tests & Quality Checks

```bash
# Run domain service, model, and API request specs
bundle exec rspec spec/services spec/models spec/requests

# Style lint
bundle exec rubocop

# Static security scan
bundle exec brakeman --no-pager
```

---

## License

Released under the [MIT License](LICENSE).
