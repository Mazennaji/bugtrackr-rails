class RobotsTxtGenerator
  def initialize(user_agent: "*", disallow_paths: "/admin\n/api/", sitemap_url: "https://bugtrackr.dev/sitemap.xml")
    @user_agent = user_agent.to_s.strip.presence || "*"
    @disallow_paths = disallow_paths.to_s.lines.map(&:strip).reject(&:empty?)
    @sitemap_url = sitemap_url.to_s.strip
  end

  def call
    lines = [ "User-agent: #{@user_agent}" ]
    if @disallow_paths.empty?
      lines << "Disallow:"
    else
      @disallow_paths.each { |p| lines << "Disallow: #{p}" }
    end
    lines << "Sitemap: #{@sitemap_url}" unless @sitemap_url.empty?

    {
      user_agent: @user_agent,
      rule_count: @disallow_paths.size,
      content: lines.join("\n")
    }
  end
end
