class LabResultImport
  include Mongoid::Document
  include Mongoid::Timestamps

  STATUSES = %w[pending processing completed failed].freeze

  field :status, type: String, default: "pending"
  field :error_message, type: String
  field :original_filename, type: String
  field :processed_at, type: Time
  field :file_content, type: String

  validates :status, inclusion: { in: STATUSES }
  validates :original_filename, presence: true
  validates :file_content, presence: true, on: :create

  scope :recent, -> { order(created_at: :desc) }

  def pending?
    status == "pending"
  end

  def processing?
    status == "processing"
  end

  def completed?
    status == "completed"
  end

  def failed?
    status == "failed"
  end
end
