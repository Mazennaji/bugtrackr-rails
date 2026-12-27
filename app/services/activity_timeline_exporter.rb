class ActivityTimelineExporter
  def initialize(project:, limit: 50)
    @project = project
    @limit = limit.to_i.clamp(10, 200)
  end

  def call
    events = Activity.joins(issue: :column)
                     .where(columns: { project_id: @project.id })
                     .includes(:user, :issue)
                     .order(created_at: :desc)
                     .limit(@limit)
                     .to_a

    lines = [ "# Activity Timeline: #{@project.name}", "", "Events exported: #{events.size}", "" ]
    events.each do |ev|
      actor = ev.user ? ev.user.name : "System"
      lines << "- #{ev.created_at.utc.strftime('%Y-%m-%d %H:%M UTC')} | #{actor} #{ev.action} ##{ev.issue_id} (#{ev.issue&.title})"
    end

    {
      event_count: events.size,
      events: events,
      markdown: lines.join("\n")
    }
  end
end
