class StakeholderBriefBuilder
  AUDIENCES = %w[executive client engineering].freeze

  def initialize(project:, audience: "executive")
    @project = project
    @audience = AUDIENCES.include?(audience.to_s) ? audience.to_s : "executive"
  end

  def call
    columns = @project.columns.order(:position).to_a
    done_col_id = columns.size > 1 ? columns.last.id : nil
    issues = @project.issues.includes(:column, :assignee, :labels).to_a
    done_issues, open_issues = issues.partition { |i| done_col_id && i.column_id == done_col_id }

    recent_wins = done_issues.select { |i| i.updated_at >= 7.days.ago }
                             .sort_by { |i| -i.updated_at.to_i }
    upcoming = open_issues.select { |i| i.due_date.present? && i.due_date >= Time.current && i.due_date <= 7.days.from_now }
                          .sort_by(&:due_date)
    overdue = open_issues.select { |i| i.due_date.present? && i.due_date < Time.current }
    critical_open = open_issues.select { |i| i.priority == "critical" }

    rag_status, rag_color, rag_summary = compute_rag(overdue.size, critical_open.size, open_issues.size)
    completion_pct = issues.any? ? ((done_issues.size.to_f / issues.size) * 100).round : 0

    workstreams = @project.labels.order(:name).filter_map do |lbl|
      tagged = issues.select { |i| i.labels.any? { |l| l.id == lbl.id } }
      next if tagged.empty?

      shipped_n = tagged.count { |i| done_col_id && i.column_id == done_col_id }
      {
        label: lbl,
        total: tagged.size,
        shipped: shipped_n,
        pct: ((shipped_n.to_f / tagged.size) * 100).round
      }
    end

    summary = {
      audience: @audience,
      generated_at: Time.current,
      rag_status: rag_status,
      rag_color: rag_color,
      rag_summary: rag_summary,
      completion_pct: completion_pct,
      total_issues: issues.size,
      shipped_total: done_issues.size,
      open_total: open_issues.size,
      recent_wins: recent_wins,
      upcoming: upcoming,
      overdue: overdue,
      critical_open: critical_open,
      workstreams: workstreams
    }

    summary.merge(markdown: render_markdown(summary))
  end

  private

  def compute_rag(overdue_n, critical_n, open_n)
    if critical_n >= 2 || overdue_n >= 4
      [ "RED", "#ef4444", "Requires attention: #{critical_n} critical open item(s) and #{overdue_n} overdue deliverable(s)." ]
    elsif critical_n == 1 || overdue_n.positive?
      [ "AMBER", "#f59e0b", "Watch closely: #{overdue_n} overdue item(s) and #{critical_n} critical item(s) across #{open_n} open tasks." ]
    else
      [ "GREEN", "#22c55e", "On schedule: zero overdue deliverables and zero open critical incidents." ]
    end
  end

  def render_markdown(data)
    heading = case @audience
    when "client" then "Client Delivery Update: #{@project.name}"
    when "engineering" then "Engineering Sync Brief: #{@project.name}"
    else "Executive Stakeholder Brief: #{@project.name}"
    end

    lines = [
      "# #{heading}",
      "",
      "- **Date:** #{data[:generated_at].strftime('%B %d, %Y')}",
      "- **Status:** #{data[:rag_status]} (#{data[:rag_summary]})",
      "- **Overall Completion:** #{data[:completion_pct]}% (#{data[:shipped_total]} delivered / #{data[:total_issues]} total scope)",
      "",
      "## Shipped Highlights (Last 7 Days)"
    ]

    if data[:recent_wins].any?
      data[:recent_wins].first(10).each do |issue|
        suffix = @audience == "client" ? "" : " (##{issue.id}, #{issue.priority})"
        lines << "- **#{issue.title}**#{suffix}"
      end
    else
      lines << "- Active execution in progress; next batch of deliverables is staged for completion."
    end

    lines << ""
    lines << "## Upcoming Target Deliveries (Next 7 Days)"
    if data[:upcoming].any?
      data[:upcoming].first(10).each do |issue|
        lines << "- **#{issue.title}** (Target: #{issue.due_date.strftime('%b %d')})"
      end
    else
      lines << "- No fixed deadlines scheduled within the next 7 days."
    end

    if @audience != "client"
      lines << ""
      lines << "## Attention & Escalation Items"
      attention = (data[:critical_open] + data[:overdue]).uniq(&:id)
      if attention.any?
        attention.first(10).each do |issue|
          lines << "- **##{issue.id} #{issue.title}** [#{issue.priority.to_s.upcase}] (Owner: #{issue.assignee&.name || 'Unassigned'})"
        end
      else
        lines << "- No escalations or blockers requiring leadership intervention."
      end
    end

    if data[:workstreams].any?
      lines << ""
      lines << "## Progress by Workstream"
      data[:workstreams].each do |ws|
        lines << "- **#{ws[:label].name}**: #{ws[:pct]}% complete (#{ws[:shipped]}/#{ws[:total]})"
      end
    end

    lines.join("\n")
  end
end
