class StorageQuotaAuditor
  def initialize(project:)
    @project = project
  end

  def call
    issue_ids = @project.issues.pluck(:id)
    attachments = if issue_ids.empty?
                    []
    else
                    ActiveStorage::Attachment.where(record_type: "Issue", record_id: issue_ids).includes(:blob).to_a
    end

    total_bytes = attachments.sum { |a| a.blob.byte_size }
    largest = attachments.sort_by { |a| -a.blob.byte_size }.first(10)
    by_type = attachments.group_by { |a| a.blob.content_type.to_s }.transform_values(&:size)

    {
      file_count: attachments.size,
      total_bytes: total_bytes,
      total_mb: (total_bytes.to_f / 1.megabyte).round(2),
      largest: largest,
      by_type: by_type
    }
  end
end
