# This file is auto-generated from the current state of the database. Instead
# of editing this file, please use the migrations feature of Active Record to
# incrementally modify your database, and then regenerate this schema definition.
#
# This file is the source Rails uses to define your schema when running `bin/rails
# db:schema:load`. When creating a new database, `bin/rails db:schema:load` tends to
# be faster and is potentially less error prone than running all of your
# migrations from scratch. Old migrations may fail to apply correctly if those
# migrations use external dependencies or application code.
#
# It's strongly recommended that you check this file into your version control system.

ActiveRecord::Schema[8.1].define(version: 2026_12_07_100015) do
  # These are extensions that must be enabled in order to support this database
  enable_extension "pg_catalog.plpgsql"

  create_table "active_storage_attachments", force: :cascade do |t|
    t.bigint "blob_id", null: false
    t.datetime "created_at", null: false
    t.string "name", null: false
    t.bigint "record_id", null: false
    t.string "record_type", null: false
    t.index ["blob_id"], name: "index_active_storage_attachments_on_blob_id"
    t.index ["record_type", "record_id", "name", "blob_id"], name: "index_active_storage_attachments_uniqueness", unique: true
  end

  create_table "active_storage_blobs", force: :cascade do |t|
    t.bigint "byte_size", null: false
    t.string "checksum"
    t.string "content_type"
    t.datetime "created_at", null: false
    t.string "filename", null: false
    t.string "key", null: false
    t.text "metadata"
    t.string "service_name", null: false
    t.index ["key"], name: "index_active_storage_blobs_on_key", unique: true
  end

  create_table "active_storage_variant_records", force: :cascade do |t|
    t.bigint "blob_id", null: false
    t.string "variation_digest", null: false
    t.index ["blob_id", "variation_digest"], name: "index_active_storage_variant_records_uniqueness", unique: true
  end

  create_table "activities", force: :cascade do |t|
    t.string "action", null: false
    t.datetime "created_at", null: false
    t.bigint "issue_id", null: false
    t.jsonb "metadata", default: {}, null: false
    t.datetime "updated_at", null: false
    t.bigint "user_id", null: false
    t.index ["issue_id", "created_at"], name: "index_activities_on_issue_id_and_created_at"
    t.index ["issue_id"], name: "index_activities_on_issue_id"
    t.index ["user_id"], name: "index_activities_on_user_id"
  end

  create_table "bookmarks", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.bigint "issue_id", null: false
    t.datetime "updated_at", null: false
    t.bigint "user_id", null: false
    t.index ["issue_id"], name: "index_bookmarks_on_issue_id"
    t.index ["user_id", "issue_id"], name: "index_bookmarks_on_user_id_and_issue_id", unique: true
    t.index ["user_id"], name: "index_bookmarks_on_user_id"
  end

  create_table "columns", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.string "name"
    t.integer "position"
    t.bigint "project_id", null: false
    t.datetime "updated_at", null: false
    t.index ["project_id"], name: "index_columns_on_project_id"
  end

  create_table "comment_reactions", force: :cascade do |t|
    t.bigint "comment_id", null: false
    t.datetime "created_at", null: false
    t.string "emoji", null: false
    t.datetime "updated_at", null: false
    t.bigint "user_id", null: false
    t.index ["comment_id", "user_id", "emoji"], name: "index_comment_reactions_uniqueness", unique: true
    t.index ["comment_id"], name: "index_comment_reactions_on_comment_id"
    t.index ["user_id"], name: "index_comment_reactions_on_user_id"
  end

  create_table "comments", force: :cascade do |t|
    t.text "body"
    t.datetime "created_at", null: false
    t.bigint "issue_id", null: false
    t.datetime "updated_at", null: false
    t.bigint "user_id", null: false
    t.index ["issue_id"], name: "index_comments_on_issue_id"
    t.index ["user_id"], name: "index_comments_on_user_id"
  end

  create_table "issue_dependencies", force: :cascade do |t|
    t.bigint "blocker_id", null: false
    t.datetime "created_at", null: false
    t.bigint "issue_id", null: false
    t.datetime "updated_at", null: false
    t.index ["blocker_id"], name: "index_issue_dependencies_on_blocker_id"
    t.index ["issue_id", "blocker_id"], name: "index_issue_dependencies_on_issue_id_and_blocker_id", unique: true
    t.index ["issue_id"], name: "index_issue_dependencies_on_issue_id"
  end

  create_table "issue_labels", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.bigint "issue_id", null: false
    t.bigint "label_id", null: false
    t.datetime "updated_at", null: false
    t.index ["issue_id", "label_id"], name: "index_issue_labels_on_issue_id_and_label_id", unique: true
    t.index ["issue_id"], name: "index_issue_labels_on_issue_id"
    t.index ["label_id"], name: "index_issue_labels_on_label_id"
  end

  create_table "issue_templates", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.string "default_priority", default: "medium"
    t.text "description_template"
    t.string "name", null: false
    t.bigint "project_id", null: false
    t.string "title_prefix"
    t.datetime "updated_at", null: false
    t.index ["project_id", "name"], name: "index_issue_templates_on_project_id_and_name", unique: true
    t.index ["project_id"], name: "index_issue_templates_on_project_id"
  end

  create_table "issue_watchers", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.bigint "issue_id", null: false
    t.datetime "updated_at", null: false
    t.bigint "user_id", null: false
    t.index ["issue_id", "user_id"], name: "index_issue_watchers_on_issue_id_and_user_id", unique: true
    t.index ["issue_id"], name: "index_issue_watchers_on_issue_id"
    t.index ["user_id"], name: "index_issue_watchers_on_user_id"
  end

  create_table "issues", force: :cascade do |t|
    t.integer "assignee_id"
    t.bigint "column_id", null: false
    t.datetime "created_at", null: false
    t.text "description"
    t.datetime "due_date"
    t.string "priority"
    t.bigint "sprint_id"
    t.string "title"
    t.datetime "updated_at", null: false
    t.index ["column_id"], name: "index_issues_on_column_id"
    t.index ["sprint_id"], name: "index_issues_on_sprint_id"
  end

  create_table "labels", force: :cascade do |t|
    t.string "color", default: "#64748b", null: false
    t.datetime "created_at", null: false
    t.string "name", null: false
    t.bigint "project_id", null: false
    t.datetime "updated_at", null: false
    t.index ["project_id", "name"], name: "index_labels_on_project_id_and_name", unique: true
    t.index ["project_id"], name: "index_labels_on_project_id"
  end

  create_table "notifications", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.integer "notifiable_id"
    t.string "notifiable_type"
    t.datetime "read_at"
    t.datetime "updated_at", null: false
    t.bigint "user_id", null: false
    t.index ["user_id"], name: "index_notifications_on_user_id"
  end

  create_table "projects", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.text "description"
    t.string "name"
    t.bigint "team_id", null: false
    t.datetime "updated_at", null: false
    t.index ["team_id"], name: "index_projects_on_team_id"
  end

  create_table "saved_filters", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.string "name", null: false
    t.bigint "project_id", null: false
    t.jsonb "query_params", default: {}, null: false
    t.boolean "shared", default: false, null: false
    t.datetime "updated_at", null: false
    t.bigint "user_id", null: false
    t.index ["project_id", "user_id"], name: "index_saved_filters_on_project_id_and_user_id"
    t.index ["project_id"], name: "index_saved_filters_on_project_id"
    t.index ["user_id"], name: "index_saved_filters_on_user_id"
  end

  create_table "sprints", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.datetime "ends_at"
    t.text "goal"
    t.string "name", null: false
    t.bigint "project_id", null: false
    t.datetime "starts_at"
    t.string "status", default: "planned", null: false
    t.datetime "updated_at", null: false
    t.index ["project_id", "status"], name: "index_sprints_on_project_id_and_status"
    t.index ["project_id"], name: "index_sprints_on_project_id"
  end

  create_table "subtasks", force: :cascade do |t|
    t.boolean "completed", default: false, null: false
    t.datetime "created_at", null: false
    t.bigint "issue_id", null: false
    t.integer "position", default: 1, null: false
    t.string "title", null: false
    t.datetime "updated_at", null: false
    t.index ["issue_id", "position"], name: "index_subtasks_on_issue_id_and_position"
    t.index ["issue_id"], name: "index_subtasks_on_issue_id"
  end

  create_table "team_invitations", force: :cascade do |t|
    t.datetime "accepted_at"
    t.datetime "created_at", null: false
    t.string "email", null: false
    t.datetime "expires_at", null: false
    t.bigint "invited_by_id", null: false
    t.string "role", default: "developer", null: false
    t.bigint "team_id", null: false
    t.string "token", null: false
    t.datetime "updated_at", null: false
    t.index ["invited_by_id"], name: "index_team_invitations_on_invited_by_id"
    t.index ["team_id"], name: "index_team_invitations_on_team_id"
    t.index ["token"], name: "index_team_invitations_on_token", unique: true
  end

  create_table "team_members", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.string "role"
    t.bigint "team_id", null: false
    t.datetime "updated_at", null: false
    t.bigint "user_id", null: false
    t.index ["team_id"], name: "index_team_members_on_team_id"
    t.index ["user_id"], name: "index_team_members_on_user_id"
  end

  create_table "teams", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.string "name", null: false
    t.bigint "owner_id", null: false
    t.string "slug", null: false
    t.datetime "updated_at", null: false
    t.index ["owner_id"], name: "index_teams_on_owner_id"
    t.index ["slug"], name: "index_teams_on_slug", unique: true
  end

  create_table "users", force: :cascade do |t|
    t.boolean "admin", default: false, null: false
    t.boolean "banned", default: false, null: false
    t.datetime "created_at", null: false
    t.string "email"
    t.string "name"
    t.string "password_digest"
    t.datetime "updated_at", null: false
    t.index ["email"], name: "index_users_on_email", unique: true
  end

  create_table "webhooks", force: :cascade do |t|
    t.boolean "active", default: true, null: false
    t.datetime "created_at", null: false
    t.string "events", default: [], null: false, array: true
    t.bigint "project_id", null: false
    t.string "secret", null: false
    t.datetime "updated_at", null: false
    t.string "url", null: false
    t.index ["project_id"], name: "index_webhooks_on_project_id"
  end

  create_table "worklogs", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.bigint "issue_id", null: false
    t.datetime "logged_at", null: false
    t.integer "minutes", null: false
    t.text "note"
    t.datetime "updated_at", null: false
    t.bigint "user_id", null: false
    t.index ["issue_id", "logged_at"], name: "index_worklogs_on_issue_id_and_logged_at"
    t.index ["issue_id"], name: "index_worklogs_on_issue_id"
    t.index ["user_id"], name: "index_worklogs_on_user_id"
  end

  add_foreign_key "active_storage_attachments", "active_storage_blobs", column: "blob_id"
  add_foreign_key "active_storage_variant_records", "active_storage_blobs", column: "blob_id"
  add_foreign_key "activities", "issues"
  add_foreign_key "activities", "users"
  add_foreign_key "bookmarks", "issues"
  add_foreign_key "bookmarks", "users"
  add_foreign_key "columns", "projects"
  add_foreign_key "comment_reactions", "comments"
  add_foreign_key "comment_reactions", "users"
  add_foreign_key "comments", "issues"
  add_foreign_key "comments", "users"
  add_foreign_key "issue_dependencies", "issues"
  add_foreign_key "issue_dependencies", "issues", column: "blocker_id"
  add_foreign_key "issue_labels", "issues"
  add_foreign_key "issue_labels", "labels"
  add_foreign_key "issue_templates", "projects"
  add_foreign_key "issue_watchers", "issues"
  add_foreign_key "issue_watchers", "users"
  add_foreign_key "issues", "columns"
  add_foreign_key "issues", "sprints"
  add_foreign_key "labels", "projects"
  add_foreign_key "notifications", "users"
  add_foreign_key "projects", "teams"
  add_foreign_key "saved_filters", "projects"
  add_foreign_key "saved_filters", "users"
  add_foreign_key "sprints", "projects"
  add_foreign_key "subtasks", "issues"
  add_foreign_key "team_invitations", "teams"
  add_foreign_key "team_invitations", "users", column: "invited_by_id"
  add_foreign_key "team_members", "teams"
  add_foreign_key "team_members", "users"
  add_foreign_key "teams", "users", column: "owner_id"
  add_foreign_key "webhooks", "projects"
  add_foreign_key "worklogs", "issues"
  add_foreign_key "worklogs", "users"
end
