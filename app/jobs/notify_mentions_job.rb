class NotifyMentionsJob < ApplicationJob
  queue_as :default

  def perform(comment_id)
    comment = Comment.includes(issue: { column: { project: :team } }).find_by(id: comment_id)
    return unless comment

    team = comment.issue.column.project.team
    mentioned_users = MentionParser.extract_users(comment.body, team: team, exclude_user: comment.user)

    mentioned_users.each do |user|
      Notification.find_or_create_by!(
        user: user,
        notifiable: comment
      )
    end
  end
end
