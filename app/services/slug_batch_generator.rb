class SlugBatchGenerator
  def initialize(lines_text:)
    @lines_text = lines_text.to_s
  end

  def call
    seen = Hash.new(0)
    slugs = @lines_text.lines.map(&:strip).reject(&:empty?).map do |title|
      base = title.downcase.gsub(/[^a-z0-9]+/, "-").gsub(/\A-+|-+\z/, "")
      base = "item" if base.empty?
      seen[base] += 1
      seen[base] == 1 ? base : "#{base}-#{seen[base]}"
    end

    { count: slugs.size, slugs: slugs }
  end
end
