require "securerandom"

class PolicyTokenGenerator
  ALNUM = ("A".."Z").to_a + ("a".."z").to_a + ("0".."9").to_a

  def initialize(length: 24, mode: "alnum")
    @length = [ [ length.to_i, 8 ].max, 64 ].min
    @mode = %w[alnum hex urlsafe].include?(mode.to_s) ? mode.to_s : "alnum"
  end

  def call
    token = case @mode
    when "hex" then SecureRandom.hex((@length / 2.0).ceil).first(@length)
    when "urlsafe" then SecureRandom.urlsafe_base64(@length).first(@length)
    else Array.new(@length) { ALNUM[SecureRandom.random_number(ALNUM.size)] }.join
    end

    { mode: @mode, length: token.length, token: token }
  end
end
