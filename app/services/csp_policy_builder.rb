class CspPolicyBuilder
  def initialize(default_src: "'self'", script_src: "'self'", img_src: "'self' data:", connect_src: "'self'")
    @default_src = default_src.to_s.strip.presence || "'self'"
    @script_src = script_src.to_s.strip.presence || "'self'"
    @img_src = img_src.to_s.strip.presence || "'self' data:"
    @connect_src = connect_src.to_s.strip.presence || "'self'"
  end

  def call
    policy = [
      "default-src #{@default_src}",
      "script-src #{@script_src}",
      "img-src #{@img_src}",
      "connect-src #{@connect_src}"
    ].join("; ")

    { policy: policy, header: "Content-Security-Policy: #{policy}" }
  end
end
