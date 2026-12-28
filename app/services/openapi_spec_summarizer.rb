class OpenapiSpecSummarizer
  def call
    spec_path = Rails.root.join("swagger/v1/swagger.yaml")
    return { exists: false, paths_count: 0, operations_count: 0, paths: [] } unless File.exist?(spec_path)

    doc = YAML.safe_load_file(spec_path) || {}
    paths_hash = doc["paths"] || {}
    ops = paths_hash.sum { |_, methods| methods.is_a?(Hash) ? methods.keys.size : 0 }
    {
      exists: true,
      title: doc.dig("info", "title") || "BugTrackr API",
      version: doc.dig("info", "version") || "v1",
      paths_count: paths_hash.size,
      operations_count: ops,
      paths: paths_hash.keys.first(30)
    }
  end
end
