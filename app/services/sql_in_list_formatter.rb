class SqlInListFormatter
  def initialize(raw_items:, quote_strings: false)
    @raw_items = raw_items.to_s
    @quote_strings = quote_strings
  end

  def call
    items = @raw_items.split(/[\r\n,]+/).map(&:strip).reject(&:empty?).uniq
    formatted = items.map do |item|
      @quote_strings ? "'#{item.gsub("'", "''")}'" : item
    end

    {
      count: items.size,
      clause: "IN (#{formatted.join(', ')})"
    }
  end
end
