class MimeTypeReference
  TYPES = [
    { ext: ".json", mime: "application/json", kind: "Text / Data" },
    { ext: ".xml", mime: "application/xml", kind: "Text / Data" },
    { ext: ".csv", mime: "text/csv", kind: "Text / Data" },
    { ext: ".md", mime: "text/markdown", kind: "Text / Docs" },
    { ext: ".svg", mime: "image/svg+xml", kind: "Image / Vector" },
    { ext: ".png", mime: "image/png", kind: "Image / Raster" },
    { ext: ".webp", mime: "image/webp", kind: "Image / Raster" },
    { ext: ".pdf", mime: "application/pdf", kind: "Document" },
    { ext: ".zip", mime: "application/zip", kind: "Archive" },
    { ext: ".prom", mime: "text/plain; version=0.0.4", kind: "Observability" }
  ].freeze

  def initialize(query: nil)
    @query = query.to_s.strip.downcase
  end

  def call
    filtered = if @query.empty?
                 TYPES
    else
                 TYPES.select { |t| t[:ext].include?(@query) || t[:mime].include?(@query) || t[:kind].downcase.include?(@query) }
    end

    { query: @query, count: filtered.size, types: filtered }
  end
end
