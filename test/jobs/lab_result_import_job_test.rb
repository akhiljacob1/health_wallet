# frozen_string_literal: true

require "test_helper"

class LabResultImportJobTest < ActiveJob::TestCase
  test "performs import and marks lab_result_import as completed" do
    content = File.read(Rails.root.join("test/fixtures/hl7/John_Doe_HL7.txt"))
    lab_result_import = LabResultImport.create!(
      original_filename: "test.txt",
      file_content: content,
      status: "pending"
    )

    LabResultImportJob.perform_now(lab_result_import.id.to_s)

    lab_result_import.reload
    assert lab_result_import.completed?
    assert lab_result_import.processed_at.present?
    assert_nil lab_result_import.error_message

    assert_equal 1, Patient.count
    assert_equal "John Doe", Patient.first.name
  end

  test "on parse error marks lab_result_import as failed and sets error_message" do
    lab_result_import = LabResultImport.create!(
      original_filename: "bad.txt",
      file_content: "John Doe|not-a-date|M|REF-001\n8480-6|120|mmHg",
      status: "pending"
    )

    assert_raises(LabResultImporter::ParseError) do
      LabResultImportJob.perform_now(lab_result_import.id.to_s)
    end

    lab_result_import.reload
    assert lab_result_import.failed?
    assert_match(/Invalid date/, lab_result_import.error_message)
    assert_nil lab_result_import.processed_at
  end
end
