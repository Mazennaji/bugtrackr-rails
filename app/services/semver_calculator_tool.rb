class SemverCalculatorTool
  SEMVER_REGEX = /\A(\d+)\.(\d+)\.(\d+)(?:-([0-9A-Za-z.-]+))?\z/

  def initialize(version:)
    @raw = version.to_s.strip.delete_prefix("v")
  end

  def call
    match = @raw.match(SEMVER_REGEX)
    return { valid: false, error: "Expected MAJOR.MINOR.PATCH (e.g. 1.4.2)" } unless match

    major = match[1].to_i
    minor = match[2].to_i
    patch = match[3].to_i

    {
      valid: true,
      current: "#{major}.#{minor}.#{patch}",
      next_patch: "#{major}.#{minor}.#{patch + 1}",
      next_minor: "#{major}.#{minor + 1}.0",
      next_major: "#{major + 1}.0.0",
      git_tag: "v#{major}.#{minor}.#{patch}"
    }
  end
end
