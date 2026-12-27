class TemplatePrefixChecker
  PREFIX_PATTERN = /\A(\[[A-Za-z0-9_-]+\])/

  def initialize(project:)
    @project = project
  end

  def call
    formal_prefixes = @project.issue_templates.pluck(:title_prefix).compact.map(&:strip)
    counts = Hash.new(0)

    @project.issues.find_each do |issue|
      match = issue.title.to_s.match(PREFIX_PATTERN)
      counts[match[1]] += 1 if match
    end

    rows = counts.sort_by { |_, count| -count }.map do |prefix, count|
      { prefix: prefix, count: count, formalized: formal_prefixes.include?(prefix) }
    end

    {
      prefix_count: rows.size,
      rows: rows
    }
  end
end
