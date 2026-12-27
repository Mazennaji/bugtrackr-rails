class ChangelogGenerator
  DONE_COLUMN_PATTERN = /\b(done|closed|resolved|complete|completed)\b/i

  def initialize(project:, sprint: nil, days_window: 30)
    @project = project
    @sprint = sprint
    @days_window = days_window.to_i.clamp(1, 365)
  end

  def call
    scope = @project.issues.includes(:column, :assignee, :labels).order(updated_at: :desc)
    scope = scope.where(sprint_id: @sprint.id) if @sprint
    scope = scope.where("issues.updated_at >= ?", @days_window.days.ago) unless @sprint

    done_issues = scope.select { |issue| done_column?(issue.column) }

    sections = {
      breaking: [],
      features: [],
      fixes: [],
      other: []
    }

    done_issues.each do |issue|
      sections[categorize(issue)] << issue
    end

    contributors = done_issues.filter_map(&:assignee).uniq(&:id).sort_by(&:name)

    {
      project: @project,
      sprint: @sprint,
      days_window: @days_window,
      total_completed: done_issues.size,
      sections: sections,
      contributors: contributors,
      markdown: build_markdown(sections, contributors, done_issues.size)
    }
  end

  private

  def done_column?(column)
    return false unless column

    column.name.to_s.match?(DONE_COLUMN_PATTERN)
  end

  def categorize(issue)
    label_names = issue.labels.map { |l| l.name.to_s.downcase }
    title_down = issue.title.to_s.downcase

    if issue.priority == "critical" || label_names.any? { |n| n.match?(/breaking|security|critical/) }
      :breaking
    elsif label_names.any? { |n| n.match?(/bug|fix|hotfix/) } || title_down.match?(/\b(fix|bug|resolve|patch|crash)\b/)
      :fixes
    elsif label_names.any? { |n| n.match?(/feature|enhancement|ui|ux/) } || title_down.match?(/\b(add|create|implement|support|upgrade|feature)\b/)
      :features
    else
      :other
    end
  end

  def build_markdown(sections, contributors, total)
    header = @sprint ? "# Changelog: #{@project.name} (#{@sprint.name})" : "# Changelog: #{@project.name} (Last #{@days_window} Days)"
    lines = [
      header,
      "",
      "Generated on #{Time.current.utc.strftime('%Y-%m-%d %H:%M UTC')} | Total Completed: #{total}",
      ""
    ]

    append_section(lines, "Breaking & Critical", sections[:breaking])
    append_section(lines, "Features & Enhancements", sections[:features])
    append_section(lines, "Bug Fixes", sections[:fixes])
    append_section(lines, "Maintenance & Other", sections[:other])

    if contributors.any?
      lines << "## Contributors"
      contributors.each { |u| lines << "- #{u.name} (#{u.email})" }
      lines << ""
    end

    lines.join("\n")
  end

  def append_section(lines, heading, issues)
    return if issues.empty?

    lines << "## #{heading}"
    issues.each do |issue|
      assignee_note = issue.assignee ? " (@#{issue.assignee.name})" : ""
      lines << "- ##{issue.id} #{issue.title}#{assignee_note}"
    end
    lines << ""
  end
end
