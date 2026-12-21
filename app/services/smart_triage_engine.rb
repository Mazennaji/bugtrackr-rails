class SmartTriageEngine
  CRITICAL_TOKENS = %w[crash outage breach exploit vulnerability security fatal corruption panic down sev1 p0].freeze
  HIGH_TOKENS = %w[bug error broken exception timeout regression leak fail failed urgent latency slow 500].freeze
  LOW_TOKENS = %w[typo copy spacing rename cleanup refactor docs documentation readme cosmetic minor].freeze

  LABEL_HINTS = {
    "bug" => %w[bug error crash broken fix exception regression fail],
    "security" => %w[security auth token jwt password xss csrf injection breach permission],
    "performance" => %w[slow latency cache query memory n+1 timeout optimize throughput],
    "ui/ux" => %w[ui ux css button layout modal sidebar mobile theme hover icon],
    "backend" => %w[api job worker queue webhook database schema migration endpoint],
    "docs" => %w[docs readme guide swagger openapi comment],
    "urgent" => %w[urgent critical blocker outage hotfix asap],
    "feature" => %w[add build support create allow enable]
  }.freeze

  def initialize(project:, team:)
    @project = project
    @team = team
  end

  def call
    columns = @project.columns.order(:position).to_a
    done_col_id = columns.size > 1 ? columns.last.id : nil
    all_issues = @project.issues.includes(:column, :assignee, :labels).to_a
    open_issues = all_issues.reject { |i| done_col_id && i.column_id == done_col_id }

    members = @team ? @team.users.order(:name).to_a : []
    project_labels = @project.labels.order(:name).to_a
    open_load_by_user = build_open_load(open_issues, members)
    label_expertise = build_label_expertise(all_issues)

    candidates = open_issues.select { |i| i.assignee_id.nil? || i.labels.empty? }
    recommendations = candidates.map do |issue|
      analyze_issue(issue, members, project_labels, open_load_by_user, label_expertise)
    end

    {
      open_count: open_issues.size,
      untriaged_count: recommendations.size,
      recommendations: recommendations
    }
  end

  def apply_to_issue!(issue, actor:)
    report = call
    rec = report[:recommendations].find { |r| r[:issue].id == issue.id }
    return false unless rec

    persist_recommendation!(rec, actor: actor)
    true
  end

  def apply_all!(actor:)
    report = call
    applied = 0
    report[:recommendations].each do |rec|
      persist_recommendation!(rec, actor: actor)
      applied += 1
    end
    applied
  end

  private

  def persist_recommendation!(rec, actor:)
    issue = rec[:issue]
    updates = {}
    updates[:assignee_id] = rec[:suggested_assignee].id if issue.assignee_id.nil? && rec[:suggested_assignee]
    updates[:priority] = rec[:suggested_priority] if rec[:priority_changed]
    issue.update!(updates) if updates.any?

    if rec[:suggested_labels].any?
      merged_ids = (issue.label_ids + rec[:suggested_labels].map(&:id)).uniq
      issue.label_ids = merged_ids
    end

    issue.record_activity!(
      user: actor,
      action: updates[:assignee_id] ? "assigned" : "updated",
      metadata: { auto_triage: "applied", priority: issue.priority }
    )
  end

  def analyze_issue(issue, members, project_labels, open_load_by_user, label_expertise)
    tokens = tokenize("#{issue.title} #{issue.description}")
    reasons = []

    suggested_priority, prio_reason = classify_priority(tokens, issue.priority)
    reasons << prio_reason if prio_reason

    matched_labels = match_labels(tokens, project_labels) - issue.labels.to_a
    reasons << "Matched #{matched_labels.map(&:name).join(', ')} keywords" if matched_labels.any?

    suggested_assignee = nil
    if issue.assignee_id.nil? && members.any?
      suggested_assignee, owner_reason = pick_assignee(members, matched_labels + issue.labels.to_a, open_load_by_user, label_expertise)
      reasons << owner_reason if owner_reason
    end

    signal_count = [ prio_reason ? 1 : 0, matched_labels.any? ? 1 : 0, suggested_assignee ? 1 : 0 ].sum
    confidence = (55 + (signal_count * 14)).clamp(55, 97)

    {
      issue: issue,
      suggested_priority: suggested_priority,
      priority_changed: suggested_priority != issue.priority,
      suggested_labels: matched_labels.first(3),
      suggested_assignee: suggested_assignee,
      confidence: confidence,
      reasons: reasons.presence || [ "Balanced default assignment" ]
    }
  end

  def classify_priority(tokens, current_priority)
    if (tokens & CRITICAL_TOKENS).any?
      hit = (tokens & CRITICAL_TOKENS).first
      [ "critical", "Detected critical signal '#{hit}'" ]
    elsif (tokens & HIGH_TOKENS).any? && !%w[critical high].include?(current_priority)
      hit = (tokens & HIGH_TOKENS).first
      [ "high", "Detected defect/urgency signal '#{hit}'" ]
    elsif (tokens & LOW_TOKENS).any? && current_priority == "medium"
      hit = (tokens & LOW_TOKENS).first
      [ "low", "Detected maintenance signal '#{hit}'" ]
    else
      [ current_priority.presence || "medium", nil ]
    end
  end

  def match_labels(tokens, project_labels)
    project_labels.select do |lbl|
      key = lbl.name.downcase.strip
      direct_tokens = tokenize(key)
      hint_tokens = LABEL_HINTS.fetch(key, [])
      ((tokens & direct_tokens).any? || (tokens & hint_tokens).any?)
    end
  end

  def pick_assignee(members, relevant_labels, open_load_by_user, label_expertise)
    label_ids = relevant_labels.map(&:id)
    ranked = members.map do |user|
      affinity = label_ids.sum { |lid| label_expertise[[ user.id, lid ]].to_i }
      load = open_load_by_user[user.id].to_i
      score = (affinity * 3) - (load * 2)
      { user: user, score: score, affinity: affinity, load: load }
    end.sort_by { |r| [ -r[:score], r[:load], r[:user].id ] }

    best = ranked.first
    reason = if best[:affinity].positive?
      "#{best[:user].name} has prior domain history (#{best[:load]} open)"
    else
      "#{best[:user].name} has lightest active queue (#{best[:load]} open)"
    end
    [ best[:user], reason ]
  end

  def build_open_load(open_issues, members)
    counts = members.each_with_object({}) { |u, h| h[u.id] = 0 }
    open_issues.each do |i|
      counts[i.assignee_id] = counts[i.assignee_id].to_i + 1 if i.assignee_id
    end
    counts
  end

  def build_label_expertise(all_issues)
    expertise = Hash.new(0)
    all_issues.each do |issue|
      next unless issue.assignee_id

      issue.labels.each do |lbl|
        expertise[[ issue.assignee_id, lbl.id ]] += 1
      end
    end
    expertise
  end

  def tokenize(text)
    text.to_s.downcase.scan(/[a-z0-9+\-]+/).uniq
  end
end
