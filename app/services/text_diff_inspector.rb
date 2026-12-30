class TextDiffInspector
  def initialize(left:, right:)
    @left = left.to_s.lines.map(&:chomp)
    @right = right.to_s.lines.map(&:chomp)
  end

  def call
    removed = (@left - @right).map { |l| { type: "removed", line: l } }
    added = (@right - @left).map { |l| { type: "added", line: l } }
    unchanged = (@left & @right).map { |l| { type: "unchanged", line: l } }

    {
      added_count: added.size,
      removed_count: removed.size,
      unchanged_count: unchanged.size,
      entries: removed + added + unchanged
    }
  end
end
