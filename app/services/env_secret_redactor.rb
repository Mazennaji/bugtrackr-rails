class EnvSecretRedactor
  SENSITIVE_KEY = /(secret|token|password|passwd|key|dsn|url|auth|credential)/i

  def initialize(env_text:)
    @env_text = env_text.to_s
  end

  def call
    redacted_count = 0
    lines = @env_text.lines.map do |line|
      stripped = line.chomp("\r\n").chomp("\n")
      if stripped.empty? || stripped.start_with?("#") || !stripped.include?("=")
        stripped
      else
        key, val = stripped.split("=", 2)
        if key.match?(SENSITIVE_KEY) && !val.to_s.strip.empty?
          redacted_count += 1
          "#{key}=[REDACTED]"
        else
          stripped
        end
      end
    end

    { redacted_count: redacted_count, output: lines.join("\n") }
  end
end
