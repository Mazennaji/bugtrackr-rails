class MarkdownChecklistImporter
  TOP_TASK_REGEX = /\A[-*]\s*(?:\[([ xX])\]\s*)?(.+)\z/
  SUB_TASK_REGEX = /\A(?:\s{2,}|\t+)[-*]\s*(?:\[([ xX])\]\s*)?(.+)\z/
  HEADING_REGEX = /\A\#{1,3}\s+(.+)\z/

  def initialize(project:, markdown_text:)
    @project = project
    @markdown_text = markdown_text.to_s
  end

  def parse
    labels_by_down = @project.labels.each_with_object({}) { |l, h| h[l.name.downcase] = l }
    items = []
    current_item = nil
    current_section = nil

    @markdown_text.each_line do |raw_line|
      rstrip_line = raw_line.chomp
      next if rstrip_line.strip.blank?

      if (heading_match = rstrip_line.strip.match(HEADING_REGEX))
        current_section = heading_match[1].strip
        next
      end

      if current_item && (sub_match = rstrip_line.match(SUB_TASK_REGEX))
        done = sub_match[1].to_s.downcase == "x"
        st_title = sub_match[2].to_s.strip
        current_item[:subtasks] << { title: st_title, completed: done } if st_title.present?
        next
      end

      next unless (top_match = rstrip_line.strip.match(TOP_TASK_REGEX))

      completed = top_match[1].to_s.downcase == "x"
      title, priority, matched_labels = extract_metadata(top_match[2].to_s, labels_by_down)
      next if title.blank?

      current_item = {
        title: title,
        section: current_section,
        completed: completed,
        priority: priority,
        labels: matched_labels,
        subtasks: []
      }
      items << current_item
    end

    items
  end

  def import!(column:, actor:, sprint: nil)
    parsed = parse
    return [] if parsed.empty?

    columns = @project.columns.order(:position).to_a
    done_col = columns.size > 1 ? columns.last : column
    created = []

    ActiveRecord::Base.transaction do
      parsed.each do |entry|
        target_col = entry[:completed] && done_col ? done_col : column
        desc = entry[:section].present? ? "Imported from section: #{entry[:section]}" : nil

        issue = target_col.issues.create!(
          title: entry[:title],
          description: desc,
          priority: entry[:priority],
          sprint: sprint
        )

        issue.labels = entry[:labels] if entry[:labels].any?

        entry[:subtasks].each_with_index do |st, idx|
          issue.subtasks.create!(
            title: st[:title],
            completed: st[:completed],
            position: idx + 1
          )
        end

        issue.record_activity!(
          user: actor,
          action: "created",
          metadata: { source: "markdown_checklist", subtasks: entry[:subtasks].size }
        )
        created << issue
      end
    end

    created
  end

  private

  def extract_metadata(raw_title, labels_by_down)
    priority = "medium"
    matched_labels = []

    cleaned = raw_title.dup
    Issue::PRIORITIES.each do |prio|
      pattern = /(?:\[#{prio}\]|(?:@|!)#{prio}\b)/i
      if cleaned.match?(pattern)
        priority = prio
        cleaned.gsub!(pattern, "")
      end
    end

    cleaned.scan(/#([a-zA-Z0-9_\/\-]+)/).flatten.each do |tag_name|
      lbl = labels_by_down[tag_name.downcase]
      if lbl
        matched_labels << lbl
        cleaned.gsub!(/##{Regexp.escape(tag_name)}\b/i, "")
      end
    end

    [ cleaned.squish, priority, matched_labels.uniq ]
  end
end
