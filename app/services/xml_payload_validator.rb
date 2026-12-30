require "nokogiri"

class XmlPayloadValidator
  def initialize(xml_text:)
    @xml_text = xml_text.to_s
  end

  def call
    return { valid: false, error: "XML input is empty" } if @xml_text.strip.empty?

    doc = Nokogiri::XML(@xml_text) { |config| config.strict }
    root = doc.root
    return { valid: false, error: "Missing root XML element" } unless root

    { valid: true, root_name: root.name, element_count: doc.xpath("//*").size }
  rescue Nokogiri::XML::SyntaxError => e
    { valid: false, error: e.message.lines.first.to_s.strip }
  end
end
