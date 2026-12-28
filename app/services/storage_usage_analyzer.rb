class StorageUsageAnalyzer
  def call
    blobs = ActiveStorage::Blob.order(byte_size: :desc).limit(15).to_a
    total_blobs = ActiveStorage::Blob.count
    total_bytes = ActiveStorage::Blob.sum(:byte_size)
    {
      total_blobs: total_blobs,
      total_bytes: total_bytes,
      total_mb: (total_bytes / 1_048_576.0).round(2),
      largest_blobs: blobs
    }
  end
end
