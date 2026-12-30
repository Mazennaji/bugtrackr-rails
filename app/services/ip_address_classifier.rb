require "ipaddr"

class IpAddressClassifier
  def initialize(ip:)
    @ip = ip.to_s.strip
  end

  def call
    return { valid: false, error: "IP address cannot be empty" } if @ip.empty?

    addr = IPAddr.new(@ip)
    {
      valid: true,
      address: addr.to_s,
      family: addr.ipv4? ? "IPv4" : "IPv6",
      loopback: addr.loopback?,
      private: addr.private?,
      integer_value: addr.to_i
    }
  rescue IPAddr::InvalidAddressError => e
    { valid: false, error: e.message }
  end
end
