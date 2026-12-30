require "erb"

class MarkdownPreviewRenderer
  def initialize(markdown:)
    @markdown = markdown.to_s
  end

  def call
    lines = @markdown.lines.map(&:chomp)
    html_lines = lines.map do |line|
      escaped = ERB::Util.html_escape(line)
      if escaped.start_with?("### ")
        "<h3>#{escaped.delete_prefix('### ')}</h3>"
      elsif escaped.start_with?("## ")
        "<h2>#{escaped.delete_prefix('## ')}</h2>"
      elsif escaped.start_with?("# ")
        "<h1>#{escaped.delete_prefix('# ')}</h1>"
      elsif escaped.start_with?("- ")
        "<li>#{format_inline(escaped.delete_prefix('- '))}</li>"
      elsif escaped.strip.empty?
        ""
      else
        "<p>#{format_inline(escaped)}</p>"
      end
    end

    { line_count: lines.size, html: html_lines.reject(&:empty?).join("\n") }
  end

  private

  def format_inline(text)
    text.gsub(/\*\*(.+?)\*\*/, '<strong>\1</strong>')
        .gsub(/`(.+?)`/, '<code>\1</code>')
  end
end
