class UrlPathSplitter
  def initialize(path:)
    @path = path.to_s.strip
  end

  def call
    clean = @path.split("?", 2).first.to_s
    segments = clean.split("/").reject(&:empty?)
    ext = File.extname(segments.last.to_s)

    {
      normalized_path: "/#{segments.join('/')}",
      depth: segments.size,
      segments: segments,
      extension: ext.empty? ? "(none)" : ext
    }
  end
end
