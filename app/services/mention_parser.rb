class MentionParser
  MENTION_REGEX = /(?<!\w)@([a-zA-Z0-9._+-]+(?:@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,})?)/

  def self.extract_users(text, team:, exclude_user: nil)
    return [] if text.blank? || team.nil?

    tokens = text.scan(MENTION_REGEX).flatten.map(&:downcase).uniq
    return [] if tokens.empty?

    members = team.members.active
    members = members.where.not(id: exclude_user.id) if exclude_user

    members.select do |member|
      email = member.email.downcase
      local_part = email.split("@").first
      name_handle = member.name.downcase.gsub(/\s+/, "")

      tokens.include?(email) || tokens.include?(local_part) || tokens.include?(name_handle)
    end
  end
end
