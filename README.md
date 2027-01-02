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

> **System Design Tiers**: Presentation UI & API Clients, Edge Security & Auth Middleware (Rate Limiting, CSRF, JWT HS256, RBAC), Web & API v1 Routing, 305 Modular Domain Services, Asynchronous Job & Webhook Bus, Relational Database (23 tables) & Active Storage, and Automated Quality Gates.

### System Design Principles

- **Dual-Mode Authentication**: Stateful session cookies (`Web::BaseController`) for browser workspaces and stateless HS256 JWT bearer tokens (`ApplicationController#authenticate_user!`) for `/api/v1/*` consumers.
- **Role-Based Access Control (RBAC)**: Team-scoped endpoints enforce `owner`, `manager`, `developer`, and `viewer` permissions via `TeamAuthorizable`.
- **Isolated Domain Service Layer**: 305 single-responsibility service objects under `app/services/` encapsulate analytics, forecasting, security header builders, schema auditors, and developer utilities.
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

Open **`http://localhost:3000/`** for the full-stack Web Workspace and Tools Hub (`/commands`):

- **Core Planning & Workspace Views**: Kanban Board (`/board`) with drag-and-drop, quick filters, and compact/detailed cards; Swimlanes (`/swimlanes`), Backlog Grooming (`/backlog`), Spreadsheet Grid Batch Editor (`/grid_edit`), Due-Date Calendar (`/calendar` + `.ics` export), Gantt Schedule (`/gantt`), Sprints (`/sprints`), Capacity Planner (`/planner`), Sprint Auto-Composer (`/sprint_composer`), Issue Detail with quick actions & Git helpers (`/issues/:id`), Global Search (`/search`), Bookmarks (`/bookmarks`), Saved Views (`/saved_views`), Activity Feed (`/activity`), and Directory (`/directory`).
- **Engineering Intelligence & Forecasting**: Delivery Forecast (`/forecast`), Completion ETA (`/completion_eta`), Velocity Band (`/velocity_band`), Burndown (`/burndown`), Cumulative Flow (`/cfd`), Cycle-Time Percentiles (`/cycle_time`), Dependency Graph (`/dependency_graph`), Critical Path (`/critical_path`), Board Hygiene (`/hygiene`), Project Scorecard (`/scorecard`), Risk Register (`/risks`), Workload Fairness (`/fairness_gauge`), Column Bottlenecks (`/column_bottleneck`), and Label/Spec Audits (`/label_audit`, `/acceptance_audit`, `/spec_clarity`).
- **Automation & Operations**: Smart Auto-Triage (`/auto_triage`), Bulk Priority & Label Actions (`/bulk_priority`, `/bulk_label`, `/bulk_due_date`, `/bulk_archive`), SLA & Escalation Monitor (`/sla_monitor`, `/escalation_radar`), Incident War Room (`/incidents`), Playbooks (`/playbooks`), Decision Log ADRs (`/decisions`), Structured Query Console (`/query`), Email Studio (`/emails`), Atom Feeds (`/feeds`), and Audit Log (`/audit_log`).
- **Security & HTTP Header Tools**: CSP Builder (`/csp_header_tool`, `/csp_builder`), CORS Builder (`/cors_header_tool`, `/cors_headers`), HSTS Builder (`/hsts_builder`), Referrer & Permissions Policy (`/referrer_policy_tool`), Cache-Control Builder (`/cache_control_tool`, `/cache_header_tool`), Isolation Headers (`/nosniff_header_tool`), JWT Inspector/Builder (`/jwt_inspector`, `/jwt_builder`), HMAC & Hash Digests (`/hmac_tool`, `/hash_digest_tool`), `robots.txt` & Sitemap XML (`/robots_txt_tool`, `/sitemap_xml_tool`), TLS & Cross-Domain Headers (`/tls_header_tool`), UUID v4 Generator (`/uuid_v4_tool`), and Password Entropy (`/password_audit`).
- **Database & Schema Auditors**: Schema Version Checker (`/schema_version_audit`), Table Row Estimator (`/table_row_audit`), Primary & Foreign Key Auditors (`/primary_key_audit`, `/foreign_key_audit`), Index Coverage (`/index_coverage_audit`), Column Nullability & Naming (`/nullability_audit`, `/table_naming_audit`), Column Type Auditor (`/column_type_audit`), Query EXPLAIN & Benchmarks (`/query_explain`, `/db_benchmark`), and Schema DDL Exporter (`/schema_ddl`).
- **Developer, Text & Network Utilities**: JSON Pretty, Depth, Remapper, Diff & Schema Infer (`/json_pretty_tool`, `/json_depth_tool`, `/json_remap`, `/json_diff_tool`, `/json_schema_infer`), YAML Validator (`/yaml_validator`), CSV Header Inspector (`/csv_header_tool`), Regex Tester (`/regex_tester_tool`), Base64 Codec (`/base64_tool`), URL Query Parser (`/query_string_tool`), IPv4 CIDR Range (`/cidr_range_tool`), Hex Color Converter (`/hex_color_tool`), Case & Slugify Tools (`/text_case_tool`, `/slugify_batch`), Line Endings & Word Frequency (`/line_ending_tool`, `/word_frequency_tool`), SemVer Comparator (`/semver_compare_tool`), and Date/Week/Month/Quarter/Timezone Calculators (`/week_number_tool`, `/month_bounds`, `/quarter_bounds`, `/leap_year_tool`, `/timezone_offset_tool`, `/epoch_duration_tool`).
- **Status & Telemetry Probes**: Web JSON probes (`/status.json`, `/status/up.json`, `/status/ready.json`, `/status/health.json`, `/status/ping.json`, `/status/info.json`, `/status/version.json`, `/status/metrics.json`, `/status/build.json`, `/healthz`, `/readyz`, `/livez`) and API v1 telemetry (`/api/v1/metrics`, `/api/v1/metrics.prom`, `/api/v1/diagnostics`, `/api/v1/counts`, `/api/v1/worklog_stats`, `/api/v1/comment_stats`, `/api/v1/attachment_stats`, `/api/v1/subtask_stats`, `/api/v1/sprint_stats`, `/api/v1/label_stats`, `/api/v1/watcher_stats`, `/api/v1/activity_counts`).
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
