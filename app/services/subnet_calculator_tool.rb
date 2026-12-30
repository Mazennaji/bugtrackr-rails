require "ipaddr"

class SubnetCalculatorTool
  def initialize(cidr:)
    @cidr = cidr.to_s.strip
  end

  def call
    return { valid: false, error: "CIDR cannot be empty" } if @cidr.empty?

    net = IPAddr.new(@cidr)
    return { valid: false, error: "Only IPv4 CIDR is supported" } unless net.ipv4?

    range = net.to_range
    prefix = net.prefix
    total_ips = 2**(32 - prefix)
    usable_hosts = prefix >= 31 ? total_ips : [ total_ips - 2, 0 ].max
    mask = IPAddr.new("255.255.255.255").mask(prefix).to_s

    {
      valid: true,
      cidr: "#{net}/#{prefix}",
      network: range.first.to_s,
      broadcast: range.last.to_s,
      netmask: mask,
      total_ips: total_ips,
      usable_hosts: usable_hosts
    }
  rescue IPAddr::InvalidAddressError, IPAddr::AddressFamilyError => e
    { valid: false, error: e.message }
  end
end
