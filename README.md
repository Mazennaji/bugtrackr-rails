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

BugTrackr is a backend API for issue tracking and Kanban project management, built with Ruby on Rails 8.1 in API-only mode. It handles team workspaces, role-based permissions, live board updates over WebSockets, file attachments, email notifications, and an admin control panel.

---

## System Architecture

<p align="center">
  <img src="docs/assets/system-architecture.svg" alt="BugTrackr System Architecture" width="100%" />
</p>

### How a request moves through the app

1. **Authentication** — Every protected endpoint checks the `Authorization: Bearer <token>` header in `ApplicationController#authenticate_user!`, decodes the JWT, loads the user, and immediately rejects banned accounts with `403 Forbidden`.
2. **Authorization** — Team-scoped endpoints run through `TeamAuthorizable`, verifying that the caller belongs to the team and holds one of the roles allowed for that action (`owner`, `manager`, `developer`, or `viewer`).
3. **Live board sync** — Whenever an issue is created, updated, moved across columns, or deleted, `IssuesController` broadcasts the updated board snapshot to `board_<project_id>` via Redis and ActionCable. `BoardChannel` verifies team membership before subscribing a socket.
4. **Async notifications** — Assigning an issue enqueues `NotifyAssigneeJob` on Solid Queue, which records an in-app `Notification` row and dispatches an email through `NotificationMailer`. New comments also trigger an email to the issue's assignee.

---

## Entity Relationship Diagram (Chen Notation)

<p align="center">
  <img src="docs/assets/erd-chen.svg" alt="BugTrackr ERD in Chen Notation" width="100%" />
</p>

- **Users & Teams**: A user can own multiple teams (`1:N`) and join any number of teams through `team_members` (`M:N`), where each membership carries a `role`.
- **Kanban Hierarchy**: Each team owns projects (`1:N`), each project has ordered columns (`1:N`), and each column holds issues (`1:N`).
- **Collaboration & Files**: Issues can be assigned to a team member, discussed via comments, linked to polymorphic notifications, and have multiple ActiveStorage attachments.

---

## Database Tables

The schema below reflects [db/schema.rb](db/schema.rb) on PostgreSQL 15.

### `users`
| Column | Type | Constraints / Default | Notes |
|---|---|---|---|
| `id` | `bigint` | PK | Auto-incrementing primary key |
| `name` | `string` | Required in model | Display name |
| `email` | `string` | Unique index | Stored lowercased |
| `password_digest` | `string` | Required (`has_secure_password`) | Bcrypt hash |
| `admin` | `boolean` | `NOT NULL`, default `false` | Grants `/api/v1/admin/*` access |
| `banned` | `boolean` | `NOT NULL`, default `false` | Blocks login and API requests |
| `created_at` / `updated_at` | `datetime` | `NOT NULL` | Rails timestamps |

### `teams`
| Column | Type | Constraints / Default | Notes |
|---|---|---|---|
| `id` | `bigint` | PK | Primary key |
| `name` | `string` | `NOT NULL` | Team display name |
| `slug` | `string` | `NOT NULL`, unique index | Auto-generated URL-safe slug |
| `owner_id` | `bigint` | `NOT NULL`, FK → `users.id`, indexed | Team creator/owner |
| `created_at` / `updated_at` | `datetime` | `NOT NULL` | Rails timestamps |

### `team_members`
| Column | Type | Constraints / Default | Notes |
|---|---|---|---|
| `id` | `bigint` | PK | Primary key |
| `team_id` | `bigint` | `NOT NULL`, FK → `teams.id`, indexed | Parent team |
| `user_id` | `bigint` | `NOT NULL`, FK → `users.id`, indexed | Member user (unique per team) |
| `role` | `string` | Validated: `owner`, `manager`, `developer`, `viewer` | Controls team permissions |
| `created_at` / `updated_at` | `datetime` | `NOT NULL` | Rails timestamps |

### `projects`
| Column | Type | Constraints / Default | Notes |
|---|---|---|---|
| `id` | `bigint` | PK | Primary key |
| `team_id` | `bigint` | `NOT NULL`, FK → `teams.id`, indexed | Owning team |
| `name` | `string` | Required in model | Project title |
| `description` | `text` | Nullable | Optional summary |
| `created_at` / `updated_at` | `datetime` | `NOT NULL` | Rails timestamps |

### `columns`
| Column | Type | Constraints / Default | Notes |
|---|---|---|---|
| `id` | `bigint` | PK | Primary key |
| `project_id` | `bigint` | `NOT NULL`, FK → `projects.id`, indexed | Parent project |
| `name` | `string` | Required in model | e.g., Backlog, In Progress, Done |
| `position` | `integer` | Required in model | Default ordering on the board |
| `created_at` / `updated_at` | `datetime` | `NOT NULL` | Rails timestamps |

### `issues`
| Column | Type | Constraints / Default | Notes |
|---|---|---|---|
| `id` | `bigint` | PK | Primary key |
| `column_id` | `bigint` | `NOT NULL`, FK → `columns.id`, indexed | Current Kanban column |
| `assignee_id` | `integer` | Nullable, references `users.id` | Optional assigned team member |
| `title` | `string` | Required in model | Short issue summary |
| `description` | `text` | Nullable | Detailed reproduction or notes |
| `priority` | `string` | Validated: `low`, `medium`, `high`, `critical` | Optional priority level |
| `due_date` | `datetime` | Nullable | Optional target date |
| `created_at` / `updated_at` | `datetime` | `NOT NULL` | Rails timestamps |

### `comments`
| Column | Type | Constraints / Default | Notes |
|---|---|---|---|
| `id` | `bigint` | PK | Primary key |
| `issue_id` | `bigint` | `NOT NULL`, FK → `issues.id`, indexed | Parent issue |
| `user_id` | `bigint` | `NOT NULL`, FK → `users.id`, indexed | Comment author |
| `body` | `text` | Required in model | Comment text |
| `created_at` / `updated_at` | `datetime` | `NOT NULL` | Rails timestamps |

### `notifications`
| Column | Type | Constraints / Default | Notes |
|---|---|---|---|
| `id` | `bigint` | PK | Primary key |
| `user_id` | `bigint` | `NOT NULL`, FK → `users.id`, indexed | Recipient user |
| `notifiable_type` | `string` | Polymorphic | e.g., `Issue` |
| `notifiable_id` | `integer` | Polymorphic | Target record ID |
| `read_at` | `datetime` | Nullable | `NULL` means unread |
| `created_at` / `updated_at` | `datetime` | `NOT NULL` | Rails timestamps |

### ActiveStorage Tables (File Attachments)
File uploads on `Issue` (`has_many_attached :attachments`, max 10MB, validated MIME types) use Rails' standard ActiveStorage tables:
- `active_storage_blobs` — stores `key` (unique), `filename`, `content_type`, `byte_size`, `checksum`, `service_name`
- `active_storage_attachments` — polymorphic join (`record_type`, `record_id`, `name`, `blob_id`) with a unique composite index
- `active_storage_variant_records` — stores transformed image variants (`blob_id`, `variation_digest`)

### `labels` & `issue_labels`
| Table | Key Columns | Constraints / Notes |
|---|---|---|
| `labels` | `project_id`, `name`, `color` | Unique `[project_id, name]`; hex color validated (`#RRGGBB`) |
| `issue_labels` | `issue_id`, `label_id` | Unique `[issue_id, label_id]`; enforces same-project scope |

### `activities`
| Column | Type | Constraints / Notes |
|---|---|---|
| `issue_id` / `user_id` | `bigint` | `NOT NULL`, FKs to `issues` and `users` |
| `action` | `string` | `NOT NULL` (`created`, `updated`, `moved`, `assigned`, `commented`, `labeled`, `unlabeled`) |
| `metadata` | `jsonb` | `NOT NULL`, default `{}` — stores diff/context payload |

### `issue_dependencies`
| Column | Type | Constraints / Notes |
|---|---|---|
| `issue_id` / `blocker_id` | `bigint` | `NOT NULL`, FKs to `issues`; unique pair, no self-blocking, BFS cycle detection |

### `sprints`
| Column | Type | Constraints / Notes |
|---|---|---|
| `project_id` | `bigint` | `NOT NULL`, FK → `projects.id` (referenced by nullable `issues.sprint_id`) |
| `name` / `goal` | `string` / `text` | Sprint title and optional goal |
| `status` | `string` | `planned`, `active`, `completed` (default `planned`) |
| `starts_at` / `ends_at` | `datetime` | Validated `ends_at > starts_at` |

### `issue_watchers`, `worklogs` & `webhooks`
| Table | Key Columns | Constraints / Notes |
|---|---|---|
| `issue_watchers` | `issue_id`, `user_id` | Unique `[issue_id, user_id]` — issue subscription tracking |
| `worklogs` | `issue_id`, `user_id`, `minutes`, `note`, `logged_at` | Positive integer minutes for issue time tracking |
| `webhooks` | `project_id`, `url`, `secret`, `events[]`, `active` | Signed with HMAC-SHA256 (`X-BugTrackr-Signature`) |

---

## Role-Based Permissions

Permissions are scoped per team through `TeamAuthorizable`:

| Role | What they can do |
|---|---|
| `owner` | Full control — update/delete the team, manage all roles (including owners), manage projects, columns, issues, comments, and attachments |
| `manager` | Create/update/delete projects and columns, delete issues, moderate comments, and manage non-owner team members |
| `developer` | Create, edit, and move issues; post comments; upload and delete attachments |
| `viewer` | Read-only access to teams, projects, boards, issues, comments, and attachments |

---

## API Endpoints

All routes are mounted under `/api/v1`. Interactive OpenAPI docs are available at `GET /api-docs`.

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

### Issues, Comments, Attachments, Labels, Activity, Dependencies & Sprints
| Method | Path | Description |
|---|---|---|
| `GET` / `POST` | `/api/v1/teams/:team_id/projects/:project_id/issues` | Search/filter issues (`q[...]`) or create an issue |
| `GET` / `PATCH` / `DELETE` | `/api/v1/teams/:team_id/projects/:project_id/issues/:id` | View, update, or delete an issue |
| `PATCH` | `/api/v1/teams/:team_id/projects/:project_id/issues/:id/move` | Move an issue to another column |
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
| `GET` / `POST` / `PATCH` / `DELETE` | `/api/v1/teams/:team_id/projects/:project_id/issues/:issue_id/subtasks` | Manage checklist subtasks (`PATCH .../toggle` to check/uncheck) |
| `GET` / `POST` / `PATCH` / `DELETE` | `/api/v1/teams/:team_id/projects/:project_id/issue_templates` | Reusable project issue templates |
| `GET` / `POST` / `DELETE` | `/api/v1/teams/:team_id/projects/:project_id/issues/:issue_id/comments/:comment_id/reactions` | Emoji reactions (`thumbs_up`, `rocket`, `eyes`, `heart`, `tada`, `thumbs_down`) |
| `GET` / `POST` / `PATCH` / `DELETE` | `/api/v1/teams/:team_id/projects/:project_id/saved_filters` | Private & shared project filter presets |
| `POST` | `/api/v1/teams/:team_id/projects/:project_id/issues/:id/clone` | Clone an issue with its labels and reset subtasks |
| `POST` | `/api/v1/teams/:team_id/projects/:project_id/issues/bulk` | Bulk update column, priority, assignee, or sprint across issues |
| `GET` / `POST` / `DELETE` | `/api/v1/bookmarks` | Personal bookmarked issues across accessible teams |
| `GET` / `PATCH` | `/api/v1/profile` & `/api/v1/profile/password` | Manage user profile and change password |
| `GET` | `/api/v1/search?q=...` | Global cross-project search (projects, issues, comments) |
| `GET` / `POST` / `DELETE` | `/api/v1/teams/:team_id/invitations` & `POST /api/v1/invitations/:token/accept` | Token-based team invite links |

### Built-in Web Frontend UI
Open **`http://localhost:3000/`** (served from `public/index.html`, `public/styles.css`, `public/app.js`) for a ready-to-use web interface featuring Dark/Light theme switching, Sign In / Register, Team & Project management, a drag-and-drop real-time Kanban board, Global Search, Bookmarks, Profile & Password settings, Issue detail modal (Subtasks, Clone, Comments with `@mentions`, Labels, Worklogs, Dependencies, Watchers, Attachments, Activity), Sprints, Webhooks, Analytics, CSV export, Notifications, and Admin Panel.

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

This brings up PostgreSQL 15, Redis 7, the Rails API on `http://localhost:3000`, and the Solid Queue worker.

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
# Run model and API request specs
bundle exec rspec spec/models spec/requests

# Style lint
bundle exec rubocop

# Static security scan
bundle exec brakeman --no-pager
```

---

## License

Released under the [MIT License](LICENSE).
