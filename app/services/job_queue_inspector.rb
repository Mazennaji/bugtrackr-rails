class JobQueueInspector
  def call
    adapter = ActiveJob::Base.queue_adapter.class.name
    has_queue_tables = defined?(SolidQueue::Job) && SolidQueue::Job.table_exists?
    pending_count = has_queue_tables ? SolidQueue::Job.where(finished_at: nil).count : 0
    failed_count = has_queue_tables && defined?(SolidQueue::FailedExecution) ? SolidQueue::FailedExecution.count : 0
    completed_count = has_queue_tables ? SolidQueue::Job.where.not(finished_at: nil).count : 0
    {
      adapter: adapter,
      pending: pending_count,
      failed: failed_count,
      completed: completed_count,
      solid_queue_loaded: has_queue_tables
    }
  end
end
