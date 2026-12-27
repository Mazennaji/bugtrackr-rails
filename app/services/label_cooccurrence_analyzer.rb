class LabelCooccurrenceAnalyzer
  def initialize(project:)
    @project = project
  end

  def call
    issues = @project.issues.includes(:labels).to_a
    pair_counts = Hash.new(0)

    issues.each do |issue|
      names = issue.labels.map(&:name).sort
      next if names.size < 2

      names.combination(2).each do |pair|
        pair_counts[pair] += 1
      end
    end

    top_pairs = pair_counts.sort_by { |_, count| -count }.first(15).map do |pair, count|
      { label_a: pair[0], label_b: pair[1], count: count }
    end

    {
      pair_count: top_pairs.size,
      pairs: top_pairs
    }
  end
end
