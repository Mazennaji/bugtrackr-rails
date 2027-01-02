class MarkdownStatsAnalyzer
  def initialize(markdown:)
    @markdown = markdown.to_s
  end

  def call
    lines = @markdown.lines.map(&:strip)
    {
      lines: lines.size,
      headings: lines.count { |l| l.match?(/\A\#{1,6}\s+/) },
      list_items: lines.count { |l| l.match?(/\A[-*]\s+/) },
      code_fences: lines.count { |l| l.start_with?("```") } / 2,
      links: @markdown.scan(/\[[^\]]+\]\([^)]+\)/).size
    }
  end
end
