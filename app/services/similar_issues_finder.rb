class SimilarIssuesFinder
  def initialize(issue:, limit: 5)
    @issue = issue
    @limit = limit
  end

  def call
    project = @issue.column.project
    label_ids = @issue.label_ids
    words = @issue.title.to_s.downcase.scan(/[a-z0-9]{3,}/).uniq

    candidates = project.issues.where.not(id: @issue.id).includes(:labels, :column).to_a
    scored = candidates.filter_map do |other|
      shared_labels = (other.label_ids & label_ids).size
      other_words = other.title.to_s.downcase.scan(/[a-z0-9]{3,}/).uniq
      shared_words = (other_words & words).size
      score = (shared_labels * 3) + shared_words
      next if score.zero?

      { issue: other, score: score, shared_labels: shared_labels, shared_words: shared_words }
    end

    scored.sort_by { |r| [ -r[:score], -r[:issue].id ] }.first(@limit)
  end
end
