# frozen_string_literal: true

require "test_helper"

class LabResultImportsControllerTest < ActionDispatch::IntegrationTest
  test "should get index" do
    get lab_result_imports_url
    assert_response :success
  end

  test "should get new" do
    get new_lab_result_import_url
    assert_response :success
  end

  test "should create lab_result_import and enqueue job" do
    hl7_path = Rails.root.join("test/fixtures/hl7/John_Doe_HL7.txt")
    file = Rack::Test::UploadedFile.new(hl7_path, "text/plain")

    assert_enqueued_with(job: LabResultImportJob) do
      post lab_result_imports_url, params: { lab_result_import: { file: file } }
    end

    assert_redirected_to lab_result_import_path(LabResultImport.last)

    import = LabResultImport.last
    assert_equal "John_Doe_HL7.txt", import.original_filename
    assert import.file_content.present?
    assert import.pending?
  end

  test "create without file renders new with alert" do
    post lab_result_imports_url, params: { lab_result_import: {} }

    assert_response :unprocessable_entity
    assert_select "body", /Please select a file to upload/
    assert_nil LabResultImport.last
  end

  test "should show lab_result_import" do
    import = LabResultImport.create!(
      original_filename: "test.txt",
      file_content: "John Doe|1985-03-15|M|REF-001\n8480-6|120|mmHg",
      status: "completed"
    )

    get lab_result_import_path(import)
    assert_response :success
    assert_match import.original_filename, response.body
    assert_match import.status, response.body
  end

  test "full flow: upload file, perform job, imported observations appear on assessment page" do
    hl7_path = Rails.root.join("test/fixtures/hl7/John_Doe_HL7.txt")
    file = Rack::Test::UploadedFile.new(hl7_path, "text/plain")

    post lab_result_imports_url, params: { lab_result_import: { file: file } }
    assert_redirected_to lab_result_import_path(LabResultImport.last)

    import = LabResultImport.last
    LabResultImportJob.perform_now(import.id.to_s)

    import.reload
    assert import.completed?, "Import should complete successfully"

    patient = Patient.find_by(name: "John Doe", sex_at_birth: "Male")
    assert patient, "Patient should be created"
    assessment = patient.assessments.find_by(reference: "REF-2024-001")
    assert assessment, "Assessment should be created"
    assert assessment.observations.any?, "Observations should be imported"

    get assessment_path(assessment)
    assert_response :success
    assert_match "Blood Pressure (Systolic)", response.body
    assert_match "120", response.body
  end
end
