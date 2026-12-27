class LabelPaletteOrganizer
  def initialize(project:)
    @project = project
  end

  def call
    labels = @project.labels.includes(:issues).order(:color, :name).to_a
    rows = labels.map do |lbl|
      { label: lbl, color: lbl.color, issue_count: lbl.issues.size }
    end

    {
      total_labels: rows.size,
      rows: rows
    }
  end
end
