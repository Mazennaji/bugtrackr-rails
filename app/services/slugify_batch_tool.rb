class SlugifyBatchTool
  def initialize(lines_text:)
    @lines_text = lines_text.to_s
  end

  def call
    items = @lines_text.lines.map(&:strip).reject(&:empty?).map do |line|
      slug = line.downcase.gsub(/[^a-z0-9]+/, "-").gsub(/\A-+|-+\z/, "")
      { source: line, slug: slug }
    end

    { count: items.size, items: items }
  end
end
