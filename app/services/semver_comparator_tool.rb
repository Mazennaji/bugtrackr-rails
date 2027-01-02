class SemverComparatorTool
  SEMVER_RE = /\A(\d+)\.(\d+)\.(\d+)\z/

  def initialize(version_a:, version_b:)
    @version_a = version_a.to_s.strip.delete_prefix("v")
    @version_b = version_b.to_s.strip.delete_prefix("v")
  end

  def call
    a = parse_parts(@version_a)
    b = parse_parts(@version_b)
    return { valid: false, error: "Expected MAJOR.MINOR.PATCH format (e.g. 1.2.3)" } unless a && b

    cmp = a <=> b
    relation = case cmp
    when -1 then "older_than"
    when 1 then "newer_than"
    else "equal_to"
    end

    {
      valid: true,
      version_a: @version_a,
      version_b: @version_b,
      comparison: cmp,
      relation: relation
    }
  end

  private

  def parse_parts(ver)
    m = ver.match(SEMVER_RE)
    return nil unless m

    [ m[1].to_i, m[2].to_i, m[3].to_i ]
  end
end
