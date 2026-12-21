class AtomFeedBuilder
  XML_ESCAPES = {
    "&" => "&amp;",
    "<" => "&lt;",
    ">" => "&gt;",
    '"' => "&quot;",
    "'" => "&apos;"
  }.freeze

  def initialize(project:, base_url:, kind: "all", limit: 30)
    @project = project
    @base_url = base_url.to_s.chomp("/")
    @kind = %w[all issues comments activities].include?(kind.to_s) ? kind.to_s : "all"
    @limit = limit.to_i.clamp(5, 100)
  end

  def call
    entries = collect_entries.sort_by { |e| -e[:updated_at].to_i }.first(@limit)
    updated_at = entries.first ? entries.first[:updated_at] : @project.updated_at

    {
      kind: @kind,
      updated_at: updated_at,
      entries: entries,
      xml: build_atom_xml(entries, updated_at)
    }
  end

  private

  def collect_entries
    items = []

    if @kind.in?(%w[all issues])
      @project.issues.includes(:column, :assignee).reorder(updated_at: :desc).limit(@limit).each do |issue|
        items << {
          uid: "tag:bugtrackr.local,2026:issue-#{issue.id}",
          badge: "Issue",
          title: "##{issue.id} [#{issue.priority.to_s.upcase}] #{issue.title}",
          summary: "Stage: #{issue.column.name} | Owner: #{issue.assignee&.name || 'Unassigned'} | #{issue.description.to_s[0, 180]}",
          author: issue.assignee&.name || "Workspace",
          url: "#{@base_url}/jump?id=#{issue.id}",
          issue_id: issue.id,
          updated_at: issue.updated_at
        }
      end
    end

    if @kind.in?(%w[all comments])
      Comment.joins(issue: :column)
             .where(columns: { project_id: @project.id })
             .includes(:user, :issue)
             .order(created_at: :desc)
             .limit(@limit)
             .each do |comment|
        items << {
          uid: "tag:bugtrackr.local,2026:comment-#{comment.id}",
          badge: "Comment",
          title: "Comment on ##{comment.issue_id}: #{comment.issue.title}",
          summary: comment.body.to_s[0, 220],
          author: comment.user.name,
          url: "#{@base_url}/jump?id=#{comment.issue_id}",
          issue_id: comment.issue_id,
          updated_at: comment.created_at
        }
      end
    end

    if @kind.in?(%w[all activities])
      Activity.joins(issue: :column)
              .where(columns: { project_id: @project.id })
              .includes(:user, :issue)
              .recent
              .limit(@limit)
              .each do |act|
        meta_text = (act.metadata || {}).map { |k, v| "#{k}=#{v}" }.join(", ")
        items << {
          uid: "tag:bugtrackr.local,2026:activity-#{act.id}",
          badge: "Event",
          title: "#{act.user.name} #{act.action} ##{act.issue_id} (#{act.issue.title})",
          summary: meta_text.presence || "Workflow #{act.action} event recorded",
          author: act.user.name,
          url: "#{@base_url}/jump?id=#{act.issue_id}",
          issue_id: act.issue_id,
          updated_at: act.created_at
        }
      end
    end

    items
  end

  def build_atom_xml(entries, updated_at)
    lines = [
      '<?xml version="1.0" encoding="UTF-8"?>',
      '<feed xmlns="http://www.w3.org/2005/Atom">',
      "  <title>#{escape_xml(@project.name)} Activity Feed</title>",
      "  <id>tag:bugtrackr.local,2026:project-#{@project.id}-#{@kind}</id>",
      "  <updated>#{updated_at.utc.iso8601}</updated>",
      "  <link href=\"#{escape_xml(@base_url)}/feeds\" rel=\"alternate\" />",
      "  <link href=\"#{escape_xml(@base_url)}/feeds/project.atom?kind=#{escape_xml(@kind)}\" rel=\"self\" />"
    ]

    entries.each do |entry|
      lines << "  <entry>"
      lines << "    <id>#{escape_xml(entry[:uid])}</id>"
      lines << "    <title>#{escape_xml(entry[:title])}</title>"
      lines << "    <updated>#{entry[:updated_at].utc.iso8601}</updated>"
      lines << "    <link href=\"#{escape_xml(entry[:url])}\" />"
      lines << "    <author><name>#{escape_xml(entry[:author])}</name></author>"
      lines << "    <category term=\"#{escape_xml(entry[:badge])}\" />"
      lines << "    <summary>#{escape_xml(entry[:summary])}</summary>"
      lines << "  </entry>"
    end

    lines << "</feed>"
    lines.join("\n")
  end

  def escape_xml(value)
    value.to_s.gsub(/[&<>"']/, XML_ESCAPES)
  end
end
