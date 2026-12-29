class CronScheduleExplainer
  FIELDS = %w[Minute Hour Day_of_Month Month Day_of_Week].freeze

  def initialize(expression:)
    @expression = expression.to_s.strip
  end

  def call
    parts = @expression.split(/\s+/)
    return { valid: false, error: "Expected 5 space-separated fields (e.g. '*/15 * * * *')", parts: [] } unless parts.size == 5

    breakdown = FIELDS.zip(parts).map do |field, val|
      { field: field.tr("_", " "), value: val, meaning: describe_part(field, val) }
    end

    { valid: true, expression: @expression, parts: breakdown }
  end

  private

  def describe_part(_field, val)
    return "Every unit (*)" if val == "*"
    return "Every #{val.delete_prefix('*/')} units" if val.start_with?("*/")

    "At #{val}"
  end
end
