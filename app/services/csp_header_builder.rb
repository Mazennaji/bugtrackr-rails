class CspHeaderBuilder
  SOURCES = %w['self' 'none' https:].freeze

  def initialize(default_src: "'self'", script_src: "'self'", img_src: "'self'", frame_ancestors: "'none'")
    @default_src = SOURCES.include?(default_src.to_s) ? default_src.to_s : "'self'"
    @script_src = SOURCES.include?(script_src.to_s) ? script_src.to_s : "'self'"
    @img_src = SOURCES.include?(img_src.to_s) ? img_src.to_s : "'self'"
    @frame_ancestors = SOURCES.include?(frame_ancestors.to_s) ? frame_ancestors.to_s : "'none'"
  end

  def call
    directives = [
      "default-src #{@default_src}",
      "script-src #{@script_src}",
      "img-src #{@img_src}",
      "frame-ancestors #{@frame_ancestors}"
    ]

    {
      directives: directives,
      header: "Content-Security-Policy: #{directives.join('; ')}"
    }
  end
end
