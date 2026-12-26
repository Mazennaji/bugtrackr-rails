class DecisionLogExtractor
  MARKER_REGEX = /\A\s*(\[DECISION\]|\[ADR\]|DECISION:|ADR:|AGREED:|RESOLVED:)\s*/i

  def initialize(project:, query: nil)
    @project = project
    @query = query.to_s.strip.downcase
  end

  def call
    comments = Comment.joins(issue: :column)
                      .where(columns: { project_id: @project.id })
                      .includes(:user, issue: :column)
                      .order(created_at: :desc)
                      .to_a

    decisions = comments.filter_map do |comment|
      body = comment.body.to_s.strip
      next unless body.match?(MARKER_REGEX)

      clean_summary = body.sub(MARKER_REGEX, "").strip
      next if @query.present? && !"#{clean_summary} #{comment.issue.title} #{comment.user.name}".downcase.include?(@query)

      {
        comment: comment,
        issue: comment.issue,
        author: comment.user,
        recorded_at: comment.created_at,
        summary: clean_summary
      }
    end

    {
      count: decisions.size,
      decisions: decisions,
      markdown: render_markdown(decisions)
    }
  end

  def record!(issue:, author:, summary:, rationale: nil)
    text = summary.to_s.strip
    raise ArgumentError, "Decision summary cannot be blank" if text.blank?

    body_lines = [ "[DECISION] #{text}" ]
    body_lines << "Rationale: #{rationale.to_s.strip}" if rationale.to_s.strip.present?

    ActiveRecord::Base.transaction do
      comment = issue.comments.create!(user: author, body: body_lines.join("\n"))
      issue.record_activity!(
        user: author,
        action: "commented",
        metadata: { decision_record: true }
      )
      comment
    end
  end

  private

  def render_markdown(decisions)
    lines = [
      "# Engineering Decision Log (ADR): #{@project.name}",
      "",
      "- **Total Recorded Decisions:** #{decisions.size}",
      "- **Exported:** #{Time.current.strftime('%Y-%m-%d %H:%M UTC')}",
      ""
    ]

    if decisions.empty?
      lines << "_No tagged decisions recorded yet._"
    else
      decisions.each_with_index do |d, idx|
        lines << "## ADR-#{format('%03d', decisions.size - idx)}: Issue ##{d[:issue].id} (#{d[:issue].title})"
        lines << "- **Author:** #{d[:author].name}"
        lines << "- **Date:** #{d[:recorded_at].strftime('%Y-%m-%d %H:%M')}"
        lines << "- **Stage:** #{d[:issue].column.name}"
        lines << ""
        lines << d[:summary]
        lines << ""
      end
    end

    lines.join("\n")
  end
end
