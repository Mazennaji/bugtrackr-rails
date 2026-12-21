class DependencyGraphRenderer
  NODE_W = 216
  NODE_H = 68
  COL_GAP = 280
  ROW_GAP = 92
  PAD_X = 28
  PAD_Y = 28

  PRIORITY_STROKE = {
    "critical" => "#ef4444",
    "high" => "#f97316",
    "medium" => "#eab308",
    "low" => "#22c55e"
  }.freeze

  def initialize(project:)
    @project = project
  end

  def call
    columns = @project.columns.order(:position).to_a
    done_col_id = columns.size > 1 ? columns.last.id : nil
    deps = IssueDependency.joins(issue: :column)
                          .where(columns: { project_id: @project.id })
                          .includes(issue: :column, blocker: :column)
                          .to_a

    return empty_graph if deps.empty?

    nodes_by_id = {}
    outgoing = Hash.new { |h, k| h[k] = [] }
    in_degree = Hash.new(0)

    deps.each do |dep|
      nodes_by_id[dep.blocker_id] = dep.blocker
      nodes_by_id[dep.issue_id] = dep.issue
      in_degree[dep.blocker_id] ||= 0
      outgoing[dep.blocker_id] << dep.issue_id
      in_degree[dep.issue_id] += 1
    end

    layer_by_id, cycle_ids = assign_topological_layers(nodes_by_id.keys, outgoing, in_degree)
    positioned_nodes, max_col, max_row = position_nodes(nodes_by_id, layer_by_id, done_col_id, cycle_ids)
    edges = build_svg_edges(deps, positioned_nodes, done_col_id)

    svg_w = [ (PAD_X * 2) + ((max_col + 1) * COL_GAP) - (COL_GAP - NODE_W), 620 ].max
    svg_h = [ (PAD_Y * 2) + ((max_row + 1) * ROW_GAP) - (ROW_GAP - NODE_H), 220 ].max

    {
      node_count: positioned_nodes.size,
      edge_count: edges.size,
      cycle_count: cycle_ids.size,
      nodes: positioned_nodes.values,
      edges: edges,
      dependencies: deps,
      svg_width: svg_w,
      svg_height: svg_h
    }
  end

  private

  def assign_topological_layers(node_ids, outgoing, in_degree)
    deg = in_degree.dup
    layers = {}
    queue = node_ids.select { |id| deg[id].to_i.zero? }.sort
    queue.each { |id| layers[id] = 0 }

    while (curr = queue.shift)
      outgoing[curr].each do |nxt|
        layers[nxt] = [ layers[nxt].to_i, layers[curr] + 1 ].max
        deg[nxt] -= 1
        queue << nxt if deg[nxt].zero?
      end
    end

    cycle_ids = node_ids.reject { |id| layers.key?(id) }
    fallback_layer = (layers.values.max || -1) + 1
    cycle_ids.each { |id| layers[id] = fallback_layer }

    [ layers, cycle_ids ]
  end

  def position_nodes(nodes_by_id, layer_by_id, done_col_id, cycle_ids)
    grouped = nodes_by_id.keys.group_by { |id| layer_by_id[id].to_i }
    positioned = {}
    max_col = grouped.keys.max.to_i
    max_row = 0

    grouped.keys.sort.each do |col_idx|
      ids = grouped[col_idx].sort
      max_row = [ max_row, ids.size - 1 ].max
      ids.each_with_index do |id, row_idx|
        issue = nodes_by_id[id]
        is_done = truthy?(done_col_id && issue.column_id == done_col_id)
        x = PAD_X + (col_idx * COL_GAP)
        y = PAD_Y + (row_idx * ROW_GAP)
        positioned[id] = {
          issue: issue,
          x: x,
          y: y,
          w: NODE_W,
          h: NODE_H,
          layer: col_idx,
          done: is_done,
          in_cycle: cycle_ids.include?(id),
          stroke: is_done ? "#22c55e" : PRIORITY_STROKE.fetch(issue.priority.to_s, "#64748b"),
          short_title: issue.title.to_s.length > 25 ? "#{issue.title.to_s[0, 24]}..." : issue.title.to_s
        }
      end
    end

    [ positioned, max_col, max_row ]
  end

  def build_svg_edges(deps, positioned_nodes, done_col_id)
    deps.filter_map do |dep|
      from = positioned_nodes[dep.blocker_id]
      to = positioned_nodes[dep.issue_id]
      next unless from && to

      x1 = from[:x] + NODE_W
      y1 = from[:y] + (NODE_H / 2.0)
      x2 = to[:x]
      y2 = to[:y] + (NODE_H / 2.0)
      ctrl_offset = [ ((x2 - x1).abs * 0.45), 36.0 ].max

      path = "M #{x1.round(1)} #{y1.round(1)} C #{(x1 + ctrl_offset).round(1)} #{y1.round(1)}, #{(x2 - ctrl_offset).round(1)} #{y2.round(1)}, #{x2.round(1)} #{y2.round(1)}"
      arrow = "#{x2.round(1)},#{y2.round(1)} #{(x2 - 7).round(1)},#{(y2 - 4.5).round(1)} #{(x2 - 7).round(1)},#{(y2 + 4.5).round(1)}"
      resolved = truthy?(done_col_id && dep.blocker.column_id == done_col_id)

      {
        blocker_id: dep.blocker_id,
        issue_id: dep.issue_id,
        path: path,
        arrow_points: arrow,
        resolved: resolved,
        color: resolved ? "#22c55e" : "#f87171"
      }
    end
  end

  def empty_graph
    { node_count: 0, edge_count: 0, cycle_count: 0, nodes: [], edges: [], dependencies: [], svg_width: 620, svg_height: 220 }
  end

  def truthy?(val)
    val ? true : false
  end
end
