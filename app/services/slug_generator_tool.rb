class SlugGeneratorTool
  def initialize(text:)
    @text = text.to_s.strip
  end

  def call
    cleaned = @text.downcase.gsub(/[^a-z0-9]+/, "-").gsub(/\A-+|-+\z/, "")
    snake = cleaned.tr("-", "_")
    {
      slug: cleaned,
      feat_branch: "feat/#{cleaned}",
      fix_branch: "fix/#{cleaned}",
      snake_case: snake,
      constant_case: snake.upcase
    }
  end
end
