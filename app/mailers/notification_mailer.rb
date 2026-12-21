class NotificationMailer < ApplicationMailer
  def issue_assigned(issue, user)
    @issue = issue
    @user = user
    @project = issue.column.project
    @team = @project.team
    @email_category = "Task Assignment"
    @email_title = "You were assigned Issue ##{issue.id}"
    @cta_url = web_jump_url(id: issue.id)

    mail(
      to: user.email,
      subject: "[#{@project.name}] Assigned to you: ##{issue.id} #{issue.title}"
    )
  end

  def comment_added(comment, user)
    @comment = comment
    @issue = comment.issue
    @user = user
    @project = @issue.column.project
    @email_category = "Discussion Update"
    @email_title = "New comment on Issue ##{@issue.id}"
    @cta_url = web_jump_url(id: @issue.id)

    mail(
      to: user.email,
      subject: "[#{@project.name}] New comment on ##{@issue.id}: #{@issue.title}"
    )
  end

  def team_invitation(invitation)
    @invitation = invitation
    @team = invitation.team
    @inviter = invitation.invited_by
    @email_category = "Workspace Invitation"
    @email_title = "Join #{@team.name}"
    @cta_url = web_invitations_url

    mail(
      to: invitation.email,
      subject: "#{@inviter.name} invited you to join #{@team.name}"
    )
  end

  def deadline_reminder(issue, user)
    @issue = issue
    @user = user
    @project = issue.column.project
    @overdue = issue.due_date.present? && issue.due_date < Time.current
    @email_category = @overdue ? "Overdue Alert" : "Deadline Reminder"
    @email_title = @overdue ? "Issue ##{issue.id} is past due" : "Upcoming deadline for Issue ##{issue.id}"
    @cta_url = web_jump_url(id: issue.id)

    mail(
      to: user.email,
      subject: "[#{@project.name}] #{@email_category}: ##{issue.id} #{issue.title}"
    )
  end

  def weekly_digest(user, project, stats = {})
    @user = user
    @project = project
    @stats = stats
    @email_category = "Weekly Digest"
    @email_title = "#{project.name} 7-Day Summary"
    @cta_url = web_digest_url(team_id: project.team_id, project_id: project.id)

    mail(
      to: user.email,
      subject: "[#{project.name}] Weekly Project Digest"
    )
  end
end
