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

```mermaid
flowchart TB
    subgraph Clients["Clients"]
        Web["Web / SPA Frontend"]
        Mobile["Mobile / CLI Client"]
        Swagger["Swagger UI (/api-docs)"]
    end

    subgraph App["Rails 8.1 API Server (Puma)"]
        Auth["JWT Auth & Ban Check<br/>(ApplicationController)"]
        RBAC["Team Role Guard<br/>(TeamAuthorizable)"]
        Controllers["REST API v1 Controllers<br/>Teams · Projects · Columns · Issues<br/>Comments · Attachments · Admin"]
        Cable["ActionCable Server (/cable)<br/>BoardChannel (JWT + Team Check)"]
        Ransack["Ransack Query Engine<br/>(Search & Filtering)"]
    end

    subgraph Async["Background Processing"]
        Worker["Solid Queue Worker<br/>(NotifyAssigneeJob)"]
        Mailer["ActionMailer<br/>(SMTP / Gmail)"]
    end

    subgraph Data["Data & Storage Layer"]
        PG[("PostgreSQL 15<br/>Primary Database")]
        Redis[("Redis 7<br/>ActionCable Pub/Sub")]
        Storage[("ActiveStorage<br/>Local Disk / S3")]
    end

    Web & Mobile & Swagger -->|HTTPS + Bearer JWT| Auth
    Web & Mobile -->|WebSocket + ?token=JWT| Cable

    Auth --> RBAC --> Controllers
    Controllers --> Ransack --> PG
    Controllers -->|CRUD & Transactions| PG
    Controllers -->|Upload / Purge Blobs| Storage
    Controllers -->|Broadcast Board State| Redis
    Controllers -->|Enqueue Jobs| Worker

    Redis -->|Push Live Updates| Cable
    Cable -->|Real-time Board JSON| Web & Mobile

    Worker -->|Create Notification| PG
    Worker -->|Deliver Email| Mailer
    Controllers -->|Comment Alert| Mailer
```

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

### Issues, Comments & Attachments
| Method | Path | Description |
|---|---|---|
| `GET` / `POST` | `/api/v1/teams/:team_id/projects/:project_id/issues` | Search/filter issues (`q[...]`) or create an issue |
| `GET` / `PATCH` / `DELETE` | `/api/v1/teams/:team_id/projects/:project_id/issues/:id` | View, update, or delete an issue |
| `PATCH` | `/api/v1/teams/:team_id/projects/:project_id/issues/:id/move` | Move an issue to another column |
| `GET` / `POST` / `DELETE` | `/api/v1/teams/:team_id/projects/:project_id/issues/:issue_id/comments` | List, add, or delete comments |
| `GET` / `POST` / `DELETE` | `/api/v1/teams/:team_id/projects/:project_id/issues/:issue_id/attachments` | List, upload, or delete file attachments |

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
