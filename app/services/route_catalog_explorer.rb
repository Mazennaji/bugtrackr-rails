class RouteCatalogExplorer
  def initialize(query: nil, verb: nil)
    @query = query.to_s.strip.downcase
    @verb = verb.to_s.strip.upcase
  end

  def call
    routes = Rails.application.routes.routes.filter_map do |r|
      path = r.path.spec.to_s.gsub("(.:format)", "")
      next if path.start_with?("/rails/") || path.start_with?("/cable")

      verb_str = r.verb.to_s.presence || "ANY"
      next if @verb.present? && !verb_str.include?(@verb)
      next if @query.present? && !path.downcase.include?(@query) && !r.defaults[:controller].to_s.downcase.include?(@query)

      { verb: verb_str, path: path, target: "#{r.defaults[:controller]}##{r.defaults[:action]}" }
    end.uniq { |x| [ x[:verb], x[:path] ] }.first(150)

    { routes: routes, count: routes.size }
  end
end
