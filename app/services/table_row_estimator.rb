class TableRowEstimator
  MODEL_MAP = {
    "users" => User,
    "teams" => Team,
    "projects" => Project,
    "issues" => Issue,
    "comments" => Comment,
    "worklogs" => Worklog,
    "subtasks" => Subtask,
    "sprints" => Sprint,
    "labels" => Label,
    "webhooks" => Webhook
  }.freeze

  def call
    total_rows = 0
    entries = MODEL_MAP.map do |table, klass|
      count = klass.count
      total_rows += count
      { table: table, row_count: count }
    end

    {
      table_count: entries.size,
      total_rows: total_rows,
      entries: entries
    }
  end
end
