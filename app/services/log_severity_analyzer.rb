class LogSeverityAnalyzer
  LEVELS = %w[ERROR WARN INFO DEBUG].freeze

  def initialize(logs:)
    @logs = logs.to_s
  end

  def call
    lines = @logs.lines.map(&:strip).reject(&:empty?)
    counts = LEVELS.each_with_object({}) { |lvl, h| h[lvl] = 0 }
    other = 0

    lines.each do |line|
      matched = LEVELS.find { |lvl| line.upcase.include?(lvl) }
      if matched
        counts[matched] += 1
      else
        other += 1
      end
    end

    { total_lines: lines.size, counts: counts, other_count: other }
  end
end
