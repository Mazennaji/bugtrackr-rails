class DependencyDotExporter
  def initialize(project:)
    @project = project
  end

  def call
    issue_ids = @project.issues.select(:id)
    deps = IssueDependency.where(issue_id: issue_ids).includes(:issue, :blocker).to_a
    lines = [ "digraph BugTrackrDependencies {", "  rankdir=LR;" ]
    deps.each do |d|
      lines << "  \"##{d.blocker_id}\" -> \"##{d.issue_id}\";"
    end
    lines << "}"
    { dot: lines.join("\n"), edge_count: deps.size }
  end
end
