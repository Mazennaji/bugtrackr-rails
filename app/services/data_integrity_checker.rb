class DataIntegrityChecker
  def call
    expired_invites = TeamInvitation.where(accepted_at: nil).where("created_at < ?", 30.days.ago).count
    orphan_attachments = ActiveStorage::Attachment.where.not(blob_id: ActiveStorage::Blob.select(:id)).count
    issues_without_col = Issue.where.not(column_id: Column.select(:id)).count
    stale_notifications = Notification.where.not(read_at: nil).where("created_at < ?", 60.days.ago).count

    checks = [
      { name: "Orphaned Issues (Missing Column)", count: issues_without_col, ok: issues_without_col.zero? },
      { name: "Orphaned Storage Attachments", count: orphan_attachments, ok: orphan_attachments.zero? },
      { name: "Expired Pending Invitations (>30d)", count: expired_invites, ok: expired_invites.zero? },
      { name: "Old Read Notifications (>60d)", count: stale_notifications, ok: stale_notifications < 100 }
    ]

    { checks: checks, healthy: checks.all? { |c| c[:ok] } }
  end
end
