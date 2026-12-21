class CollaborationAnalyzer
  SVG_W = 560
  SVG_H = 340
  CENTER_X = 280.0
  CENTER_Y = 170.0
  RADIUS = 116.0

  def initialize(project:, team:)
    @project = project
    @team = team
  end

  def call
    members = @team ? @team.users.order(:name).to_a : []
    return empty_report if members.empty?

    member_ids = members.map(&:id).to_set
    issues = @project.issues.includes(:labels, :comments, :worklogs).to_a

    pair_weights = build_pair_weights(issues, member_ids)
    member_scores = compute_member_scores(members, pair_weights)
    silos = detect_knowledge_silos(issues, members.index_by(&:id))
    network = build_circular_svg(members, member_scores, pair_weights)

    top_pairs = pair_weights.map do |(id_a, id_b), weight|
      user_a = members.find { |u| u.id == id_a }
      user_b = members.find { |u| u.id == id_b }
      { user_a: user_a, user_b: user_b, weight: weight }
    end.sort_by { |p| -p[:weight] }

    {
      member_count: members.size,
      active_links_count: top_pairs.size,
      silo_count: silos.size,
      top_pairs: top_pairs,
      silos: silos,
      network: network
    }
  end

  private

  def build_pair_weights(issues, member_ids)
    weights = Hash.new(0)

    issues.each do |issue|
      participants = Set.new
      participants.add(issue.assignee_id) if issue.assignee_id && member_ids.include?(issue.assignee_id)

      issue.comments.each do |comment|
        next unless member_ids.include?(comment.user_id)

        participants.add(comment.user_id)
        if issue.assignee_id && issue.assignee_id != comment.user_id && member_ids.include?(issue.assignee_id)
          add_pair_weight(weights, comment.user_id, issue.assignee_id, 2)
        end
      end

      issue.worklogs.each do |wl|
        next unless member_ids.include?(wl.user_id)

        participants.add(wl.user_id)
        if issue.assignee_id && issue.assignee_id != wl.user_id && member_ids.include?(issue.assignee_id)
          add_pair_weight(weights, wl.user_id, issue.assignee_id, 2)
        end
      end

      participants.to_a.combination(2) do |uid_a, uid_b|
        add_pair_weight(weights, uid_a, uid_b, 1)
      end
    end

    weights
  end

  def add_pair_weight(weights, uid_a, uid_b, delta)
    return if uid_a == uid_b

    key = uid_a < uid_b ? [ uid_a, uid_b ] : [ uid_b, uid_a ]
    weights[key] += delta
  end

  def compute_member_scores(members, pair_weights)
    scores = members.each_with_object({}) { |u, h| h[u.id] = 0 }
    pair_weights.each do |(uid_a, uid_b), w|
      scores[uid_a] = scores[uid_a].to_i + w
      scores[uid_b] = scores[uid_b].to_i + w
    end
    scores
  end

  def detect_knowledge_silos(issues, users_by_id)
    @project.labels.order(:name).filter_map do |label|
      tagged = issues.select { |i| i.labels.any? { |l| l.id == label.id } }
      next if tagged.empty?

      contributors = Set.new
      tagged.each do |issue|
        contributors.add(issue.assignee_id) if issue.assignee_id && users_by_id.key?(issue.assignee_id)
        issue.comments.each { |c| contributors.add(c.user_id) if users_by_id.key?(c.user_id) }
        issue.worklogs.each { |w| contributors.add(w.user_id) if users_by_id.key?(w.user_id) }
      end

      next unless contributors.size <= 1

      sole_user = contributors.first ? users_by_id[contributors.first] : nil
      {
        label: label,
        issue_count: tagged.size,
        bus_factor: contributors.size,
        sole_expert: sole_user
      }
    end
  end

  def build_circular_svg(members, member_scores, pair_weights)
    count = members.size
    coords_by_id = {}

    nodes = members.each_with_index.map do |user, idx|
      angle = ((2.0 * Math::PI * idx) / count) - (Math::PI / 2.0)
      x = count == 1 ? CENTER_X : (CENTER_X + (RADIUS * Math.cos(angle))).round(1)
      y = count == 1 ? CENTER_Y : (CENTER_Y + (RADIUS * Math.sin(angle))).round(1)
      node = {
        user: user,
        x: x,
        y: y,
        initials: user.name.to_s.split.map { |p| p[0] }.join.upcase[0, 2].presence || "U",
        score: member_scores[user.id].to_i
      }
      coords_by_id[user.id] = node
      node
    end

    max_w = [ pair_weights.values.max.to_i, 1 ].max
    chords = pair_weights.filter_map do |(uid_a, uid_b), w|
      na = coords_by_id[uid_a]
      nb = coords_by_id[uid_b]
      next unless na && nb

      stroke_w = (1.5 + ((w.to_f / max_w) * 4.5)).round(1)
      {
        x1: na[:x],
        y1: na[:y],
        x2: nb[:x],
        y2: nb[:y],
        weight: w,
        stroke_width: stroke_w
      }
    end

    { width: SVG_W, height: SVG_H, nodes: nodes, chords: chords }
  end

  def empty_report
    { member_count: 0, active_links_count: 0, silo_count: 0, top_pairs: [], silos: [], network: { width: SVG_W, height: SVG_H, nodes: [], chords: [] } }
  end
end
