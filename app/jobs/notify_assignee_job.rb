class NotifyAssigneeJob < ApplicationJob
  queue_as :default

  def perform(issue_id)
    issue = Issue.find_by(id: issue_id)
    return unless issue&.assignee.present?

    Notification.create!(
      user: issue.assignee,
      notifiable: issue,
      read_at: nil
    )

    return unless ENV["GMAIL_USERNAME"].present? && ENV["GMAIL_PASSWORD"].present?

    NotificationMailer.issue_assigned(issue, issue.assignee).deliver_now
  rescue StandardError => e
    Rails.logger.warn("[NotifyAssigneeJob] Email delivery skipped: #{e.message}")
  end
end
