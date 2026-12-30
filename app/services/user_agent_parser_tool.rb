class UserAgentParserTool
  def initialize(user_agent:)
    @ua = user_agent.to_s.strip
  end

  def call
    client = if @ua.match?(/curl/i) then "cURL"
    elsif @ua.match?(/Edg\//) then "Microsoft Edge"
    elsif @ua.match?(/Chrome\//) then "Google Chrome"
    elsif @ua.match?(/Firefox\//) then "Mozilla Firefox"
    elsif @ua.match?(/Safari\//) then "Safari"
    else "Other / Custom"
    end

    os = if @ua.match?(/Windows/i) then "Windows"
    elsif @ua.match?(/Mac OS X|Macintosh/i) then "macOS"
    elsif @ua.match?(/Linux/i) then "Linux"
    else "Unknown"
    end

    { user_agent: @ua, client: client, os: os, bot: @ua.match?(/bot|crawler|spider|curl/i) }
  end
end
