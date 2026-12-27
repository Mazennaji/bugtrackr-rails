class SavedFilterAuditor
  def initialize(project:)
    @project = project
  end

  def call
    filters = @project.saved_filters.includes(:user).order(:name).to_a
    shared_count = filters.count(&:shared?)

    {
      total_filters: filters.size,
      shared_count: shared_count,
      private_count: filters.size - shared_count,
      filters: filters
    }
  end
end
