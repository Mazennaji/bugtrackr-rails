class TextCaseConverter
  def initialize(text:)
    @text = text.to_s.strip
  end

  def call
    words = @text.gsub(/([a-z0-9])([A-Z])/, '\1 \2').downcase.scan(/[a-z0-9]+/)
    snake = words.join("_")
    kebab = words.join("-")
    pascal = words.map(&:capitalize).join
    camel = words.empty? ? "" : words.first + words.drop(1).map(&:capitalize).join

    {
      input: @text,
      snake_case: snake,
      kebab_case: kebab,
      pascal_case: pascal,
      camel_case: camel
    }
  end
end
