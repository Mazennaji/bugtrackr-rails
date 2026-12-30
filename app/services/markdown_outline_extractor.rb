class MarkdownOutlineExtractor
  def initialize(markdown:)
    @markdown = markdown.to_s
  end

  def call
    headings = @markdown.lines.filter_map do |line|
      m = line.strip.match(/\A(\#{1,6})\s+(.+)\z/)
      m ? { level: m[1].length, text: m[2] } : nil
    end

    links = @markdown.scan(/\[([^\]]+)\]\(([^)]+)\)/).map do |text, url|
      { text: text, url: url }
    end

    { heading_count: headings.size, link_count: links.size, headings: headings, links: links }
  end
end
