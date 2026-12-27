class RetroActionExtractor
  ACTION_PATTERN = /\b(?:TODO|ACTION|FOLLOW[- ]?UP)\s*:\s*(.+)/i
  CHECKBOX_PATTERN = /^\s*-\s*\[\s\]\s+(.+)/

  def initialize(project:, days_window: 30)
    @project = project
    @days_window = days_window.to_i.clamp(1, 180)
  end

  def call
    issues = @project.issues.includes(:column, :assignee, comments: :user)
                     .where("issues.updated_at >= ?", @days_window.days.ago)
                     .to_a

    items = []
    issues.each do |issue|
      issue.comments.each do |comment|
        comment.body.to_s.each_line do |line|
          match = line.match(ACTION_PATTERN) || line.match(CHECKBOX_PATTERN)
          next unless match

          text = match[1].to_s.strip
          next if text.blank?

          items << {
            text: text,
            issue: issue,
            author: comment.user,
            created_at: comment.created_at
          }
        end
      end
    end

    items.sort_by! { |i| -i[:created_at].to_i }

    {
      days_window: @days_window,
      total_items: items.size,
      items: items
    }
  end

  def promote_to_issue!(title:, column:, actor:, source_issue: nil)
    description = if source_issue
                    "Promoted from Retrospective Action Item on Issue ##{source_issue.id} (#{source_issue.title})."
    else
                    "Promoted from Retrospective Action Item."
    end

    issue = column.issues.create!(
      title: title.to_s.strip.truncate(140),
      description: description,
      priority: "medium"
    )
    issue.record_activity!(user: actor, action: "created", metadata: { retro_action_promoted: true, source_issue_id: source_issue&.id })
    issue
  end
end
