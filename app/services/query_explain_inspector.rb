class QueryExplainInspector
  PRESETS = {
    "issues_by_priority" => -> { Issue.where(priority: "high").limit(20) },
    "recent_activities" => -> { Activity.recent.limit(10) },
    "open_columns" => -> { Column.order(:position) },
    "users_lookup" => -> { User.limit(20) }
  }.freeze

  def initialize(preset: "issues_by_priority")
    @preset = PRESETS.key?(preset.to_s) ? preset.to_s : "issues_by_priority"
  end

  def call
    relation = PRESETS[@preset].call
    sql = relation.to_sql
    plan = ActiveRecord::Base.connection.select_values("EXPLAIN #{sql}").join("\n")
    { preset: @preset, presets: PRESETS.keys, sql: sql, plan: plan }
  end
end
