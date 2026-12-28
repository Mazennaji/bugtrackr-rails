class IssueGitHelper
  def initialize(issue:)
    @issue = issue
  end

  def call
    label_names = @issue.labels.map { |l| l.name.downcase }
    prefix = if label_names.any? { |n| n.include?("bug") || n.include?("fix") || n.include?("security") } || %w[critical high].include?(@issue.priority)
      "fix"
    else
      "feat"
    end
    slug = @issue.title.to_s.parameterize.truncate(48, omission: "")
    branch = "#{prefix}/#{@issue.id}-#{slug.presence || 'issue'}"
    commit_msg = "#{prefix}(##{@issue.id}): #{@issue.title}"
    { branch: branch, commit_msg: commit_msg, prefix: prefix }
  end
end
