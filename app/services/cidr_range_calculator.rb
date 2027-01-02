require "ipaddr"

class CidrRangeCalculator
  def initialize(cidr:)
    @cidr = cidr.to_s.strip
  end

  def call
    ip = IPAddr.new(@cidr)
    return { valid: false, error: "Only IPv4 CIDR blocks are supported" } unless ip.ipv4?

    range = ip.to_range
    total_hosts = (range.last.to_i - range.first.to_i) + 1

    {
      valid: true,
      cidr: "#{ip}/#{ip.prefix}",
      first_ip: range.first.to_s,
      last_ip: range.last.to_s,
      total_addresses: total_hosts
    }
  rescue IPAddr::InvalidAddressError, IPAddr::InvalidPrefixError
    { valid: false, error: "Expected valid IPv4 CIDR (e.g. 10.0.0.0/24)" }
  end
end
