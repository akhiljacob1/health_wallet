class LabResultImportJob < ApplicationJob
  queue_as :default

  # Stop processing after this many seconds (for small files; large files may need a higher value).
  TIMEOUT_SECONDS = 120

  def perform(lab_result_import_id)
    lab_result_import = LabResultImport.find(lab_result_import_id)
    lab_result_import.update!(status: "processing")

    Timeout.timeout(TIMEOUT_SECONDS) do
      LabResultImporter.new(lab_result_import.file_content).perform
    end

    lab_result_import.update!(
      status: "completed",
      processed_at: Time.current
    )
  rescue Timeout::Error
    lab_result_import&.update!(
      status: "failed",
      error_message: "Import timed out after #{TIMEOUT_SECONDS} seconds."
    )
    raise
  rescue StandardError => e
    lab_result_import&.update!(
      status: "failed",
      error_message: e.message
    )
    raise
  end
end
