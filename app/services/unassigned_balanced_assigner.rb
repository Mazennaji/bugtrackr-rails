class UnassignedBalancedAssigner
  def initialize(project:, team:)
    @project = project
    @team = team
  end

  def call
    cols = @project.columns.order(:position).to_a
    done_col_id = cols.size > 1 ? cols.last.id : nil
    unassigned = @project.issues.where.not(column_id: done_col_id).where(assignee_id: nil).order(created_at: :asc).to_a
    members = @team ? @team.users.order(:name).to_a : []

    loads = members.map do |user|
      open_count = @project.issues.where.not(column_id: done_col_id).where(assignee_id: user.id).count
      { user: user, open_count: open_count }
    end.sort_by { |m| m[:open_count] }

    { unassigned: unassigned, member_loads: loads }
  end

  def auto_assign!(limit: 5, actor: nil)
    data = call
    return 0 if data[:unassigned].empty? || data[:member_loads].empty?

    loads = data[:member_loads].map(&:dup)
    assigned = 0

    data[:unassigned].first(limit).each do |issue|
      loads.sort_by! { |m| m[:open_count] }
      target = loads.first
      issue.update!(assignee: target[:user])
      target[:open_count] += 1
      assigned += 1
      if actor
        Activity.create!(issue: issue, user: actor, action: "assigned", metadata: { assignee_id: target[:user].id, source: "balanced_assigner" })
      end
    end

    assigned
  end
end
