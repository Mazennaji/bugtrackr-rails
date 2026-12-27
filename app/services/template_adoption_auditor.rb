class TemplateAdoptionAuditor
  def initialize(project:)
    @project = project
  end

  def call
    templates = @project.issue_templates.order(:name).to_a
    recent_issues = @project.issues.order(created_at: :desc).limit(100).to_a

    template_stats = templates.map do |tpl|
      prefix = tpl.title_prefix.to_s.strip
      matched = if prefix.present?
                  recent_issues.count { |i| i.title.to_s.start_with?(prefix) }
      else
                  0
      end
      {
        template: tpl,
        matched_count: matched
      }
    end.sort_by { |s| -s[:matched_count] }

    prefixes = templates.filter_map { |t| t.title_prefix.presence }
    templated_issues = recent_issues.count { |i| prefixes.any? { |p| i.title.to_s.start_with?(p) } }
    adoption_pct = recent_issues.empty? ? 0.0 : ((templated_issues.to_f / recent_issues.size) * 100).round(1)

    {
      total_templates: templates.size,
      unused_templates: template_stats.select { |s| s[:matched_count].zero? }.map { |s| s[:template] },
      sampled_issues: recent_issues.size,
      templated_issues: templated_issues,
      adoption_pct: adoption_pct,
      template_stats: template_stats
    }
  end
end
