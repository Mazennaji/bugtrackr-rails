class PaginationLinkHeaderBuilder
  def initialize(base_url:, page: 2, total_pages: 5)
    @base_url = base_url.to_s.strip.chomp("?")
    @page = [ [ page.to_i, 1 ].max, [ total_pages.to_i, 1 ].max ].min
    @total_pages = [ total_pages.to_i, 1 ].max
  end

  def call
    links = [ "<#{@base_url}?page=1>; rel=\"first\"", "<#{@base_url}?page=#{@total_pages}>; rel=\"last\"" ]
    links << "<#{@base_url}?page=#{@page - 1}>; rel=\"prev\"" if @page > 1
    links << "<#{@base_url}?page=#{@page + 1}>; rel=\"next\"" if @page < @total_pages

    { page: @page, total_pages: @total_pages, header: "Link: #{links.join(', ')}" }
  end
end
