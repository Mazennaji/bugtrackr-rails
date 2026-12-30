class MarkdownTableBuilder
  def initialize(csv_text:)
    @csv_text = csv_text.to_s
  end

  def call
    lines = @csv_text.lines.map { |l| l.chomp("\r\n").chomp("\n") }.reject(&:empty?)
    return { valid: false, error: "Input is empty", markdown: "" } if lines.empty?

    rows = lines.map { |l| l.split(",").map(&:strip) }
    headers = rows.first
    separator = headers.map { "---" }
    table_rows = [ headers, separator ] + rows.drop(1)
    markdown = table_rows.map { |r| "| #{r.join(' | ')} |" }.join("\n")

    { valid: true, row_count: rows.drop(1).size, markdown: markdown }
  end
end
