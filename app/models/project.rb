class Project < ApplicationRecord
  belongs_to :team
  has_many :columns, dependent: :destroy
  has_many :issues, through: :columns
  has_many :labels, dependent: :destroy
  has_many :sprints, dependent: :destroy
  has_many :webhooks, dependent: :destroy
  has_many :issue_templates, dependent: :destroy
  has_many :saved_filters, dependent: :destroy

  validates :name, presence: true

  def board
    columns.includes(:issues)
  end
end
