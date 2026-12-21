class IssueQueryParser
  PRIORITY_RANK = { "critical" => 0, "high" => 1, "medium" => 2, "low" => 3 }.freeze
  KNOWN_FIELDS = %w[is priority stage column assignee label sprint has sort].freeze

  def initialize(project:, current_user:, query_string:)
    @project = project
    @current_user = current_user
    @query_string = query_string.to_s.strip
  end

  def call
    columns = @project.columns.order(:position).to_a
    done_col_id = columns.size > 1 ? columns.last.id : nil
    issues = @project.issues.includes(:column, :assignee, :labels, :sprint, :subtasks, :comments).to_a

    blocked_ids = resolve_unresolved_blocked_ids(done_col_id)
    tokens = tokenize(@query_string)
    sort_token = tokens.reverse.find { |t| t[:field] == "sort" && !t[:negated] }
    sort_key = sort_token ? sort_token[:value].downcase : "priority"

    filter_tokens = tokens.reject { |t| t[:field] == "sort" }
    matched = issues.select do |issue|
      filter_tokens.all? { |tok| evaluate_token(issue, tok, done_col_id, blocked_ids) }
    end

    sorted = sort_issues(matched, sort_key)

    {
      query: @query_string,
      tokens: tokens,
      sort_key: sort_key,
      total_matched: sorted.size,
      issues: sorted
    }
  end

  private

  def tokenize(raw)
    return [] if raw.blank?

    scanner_tokens = raw.scan(/(-?[a-zA-Z_]+:"[^"]+"|-?[a-zA-Z_]+:\S+|"[^"]+"|\S+)/).flatten
    scanner_tokens.map do |segment|
      negated = segment.start_with?("-") && segment.length > 1
      clean = negated ? segment[1..] : segment

      if clean.include?(":")
        field, val = clean.split(":", 2)
        f_down = field.downcase
        if KNOWN_FIELDS.include?(f_down) && val.present?
          unquoted = val.delete_prefix('"').delete_suffix('"')
          next { raw: segment, kind: :predicate, field: f_down, value: unquoted, negated: negated }
        end
      end

      phrase = clean.delete_prefix('"').delete_suffix('"')
      { raw: segment, kind: :text, field: nil, value: phrase, negated: negated }
    end
  end

  def evaluate_token(issue, tok, done_col_id, blocked_ids)
    result = if tok[:kind] == :predicate
      evaluate_predicate(issue, tok[:field], tok[:value].downcase, done_col_id, blocked_ids)
    else
      needle = tok[:value].downcase
      "##{issue.id} #{issue.title} #{issue.description}".downcase.include?(needle)
    end

    tok[:negated] ? !result : result
  end

  def evaluate_predicate(issue, field, val, done_col_id, blocked_ids)
    is_closed = done_col_id && issue.column_id == done_col_id

    case field
    when "is"
      case val
      when "open" then !is_closed
      when "closed", "done" then truthy?(is_closed)
      when "overdue" then !is_closed && issue.due_date.present? && issue.due_date < Time.current
      when "unassigned" then issue.assignee_id.nil?
      when "assigned" then issue.assignee_id.present?
      when "blocked" then blocked_ids.include?(issue.id)
      else true
      end
    when "priority"
      allowed = val.split(",").map(&:strip)
      allowed.include?(issue.priority.to_s.downcase)
    when "stage", "column"
      issue.column.name.to_s.downcase.include?(val)
    when "assignee"
      if val == "me"
        @current_user && issue.assignee_id == @current_user.id
      elsif val == "unassigned" || val == "none"
        issue.assignee_id.nil?
      else
        issue.assignee && "#{issue.assignee.name} #{issue.assignee.email}".downcase.include?(val)
      end
    when "label"
      issue.labels.any? { |l| l.name.downcase.include?(val) }
    when "sprint"
      if val == "none" || val == "backlog"
        issue.sprint_id.nil?
      else
        issue.sprint && issue.sprint.name.downcase.include?(val)
      end
    when "has"
      case val
      when "due", "deadline" then issue.due_date.present?
      when "subtasks", "checklist" then issue.subtasks.any?
      when "comments" then issue.comments.any?
      when "labels" then issue.labels.any?
      else true
      end
    else
      true
    end
  end

  def sort_issues(list, sort_key)
    case sort_key
    when "due"
      list.sort_by { |i| [ i.due_date ? 0 : 1, i.due_date || Time.current + 10.years, i.id ] }
    when "newest"
      list.sort_by { |i| [ -i.created_at.to_i, -i.id ] }
    when "oldest"
      list.sort_by { |i| [ i.created_at.to_i, i.id ] }
    when "updated"
      list.sort_by { |i| [ -i.updated_at.to_i, -i.id ] }
    else
      list.sort_by { |i| [ PRIORITY_RANK.fetch(i.priority.to_s, 4), -i.id ] }
    end
  end

  def resolve_unresolved_blocked_ids(done_col_id)
    deps = IssueDependency.joins(issue: :column)
                          .where(columns: { project_id: @project.id })
                          .includes(:blocker)
    ids = Set.new
    deps.each do |d|
      blocker_done = done_col_id && d.blocker.column_id == done_col_id
      ids.add(d.issue_id) unless blocker_done
    end
    ids
  end

  def truthy?(val)
    val ? true : false
  end
end
