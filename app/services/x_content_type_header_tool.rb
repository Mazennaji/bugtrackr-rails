class XContentTypeHeaderTool
  FRAME_OPTIONS = %w[DENY SAMEORIGIN].freeze
  COOP_OPTIONS = %w[same-origin same-origin-allow-popups unsafe-none].freeze

  def initialize(frame_option: "DENY", coop: "same-origin")
    @frame_option = FRAME_OPTIONS.include?(frame_option.to_s) ? frame_option.to_s : "DENY"
    @coop = COOP_OPTIONS.include?(coop.to_s) ? coop.to_s : "same-origin"
  end

  def call
    {
      frame_option: @frame_option,
      coop: @coop,
      headers: [
        "X-Content-Type-Options: nosniff",
        "X-Frame-Options: #{@frame_option}",
        "Cross-Origin-Opener-Policy: #{@coop}"
      ]
    }
  end
end
