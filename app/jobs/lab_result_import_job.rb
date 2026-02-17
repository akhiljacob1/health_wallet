class LabResultImportJob < ApplicationJob
  queue_as :default

  def perform(lab_result_import_id)
    lab_result_import = LabResultImport.find(lab_result_import_id)
    lab_result_import.update!(status: "processing")

    LabResultImporter.new(lab_result_import.file_content).perform

    lab_result_import.update!(
      status: "completed",
      processed_at: Time.current
    )
  rescue StandardError => e
    lab_result_import&.update!(
      status: "failed",
      error_message: e.message
    )
    raise
  end
end
