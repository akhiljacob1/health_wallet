# frozen_string_literal: true

require "test_helper"

class LabResultImporterTest < ActiveSupport::TestCase
  test "parses single patient and creates patient, assessment, and observations" do
    content = File.read(Rails.root.join("test/fixtures/hl7/John_Doe_HL7.txt"))
    LabResultImporter.new(content).perform

    patient = Patient.find_by(name: "John Doe", sex_at_birth: "Male")
    assert patient
    assert_equal Date.new(1985, 3, 15), patient.dob

    assessment = patient.assessments.find_by(reference: "REF-2024-001")
    assert assessment
    assert_equal 4, assessment.observations.count

    obs_sbp = assessment.observations.find_by(code: "8480-6")
    assert obs_sbp
    assert_equal "Blood Pressure (Systolic)", obs_sbp.name
    assert_equal 120.0, obs_sbp.value
    assert_equal "mmHg", obs_sbp.units

    obs_temp = assessment.observations.find_by(code: "8310-5")
    assert obs_temp
    assert_equal 98.6, obs_temp.value
    assert_equal "°F", obs_temp.units
  end

  test "normalizes sex at birth M to Male and F to Female" do
    content = <<~HL7
      Jane Smith|1990-07-22|F|REF-2024-002
      2708-6|98|%
    HL7
    LabResultImporter.new(content).perform

    patient = Patient.find_by(name: "Jane Smith")
    assert_equal "Female", patient.sex_at_birth
  end

  test "creates multiple patients and assessments from one file" do
    content = File.read(Rails.root.join("test/fixtures/hl7/Multiple_Patients_HL7.txt"))
    LabResultImporter.new(content).perform

    john = Patient.find_by(name: "John Doe")
    jane = Patient.find_by(name: "Jane Smith")
    josh = Patient.find_by(name: "Josh Brown")

    assert john
    assert jane
    assert josh

    assert john.assessments.find_by(reference: "REF-2024-003")
    assert jane.assessments.find_by(reference: "REF-2024-004")
    assert josh.assessments.find_by(reference: "REF-2024-005")

    assert_equal 1, john.assessments.find_by(reference: "REF-2024-003").observations.count
    assert_equal 2, jane.assessments.find_by(reference: "REF-2024-004").observations.count
    assert_equal 2, josh.assessments.find_by(reference: "REF-2024-005").observations.count
  end

  test "finds existing patient by name, dob, sex_at_birth and adds assessment" do
    Patient.create!(name: "John Doe", dob: Date.new(1985, 3, 15), sex_at_birth: "Male")

    content = File.read(Rails.root.join("test/fixtures/hl7/John_Doe_HL7.txt"))
    LabResultImporter.new(content).perform

    assert_equal 1, Patient.count
    patient = Patient.first
    assert_equal 1, patient.assessments.count
    assert_equal "REF-2024-001", patient.assessments.first.reference
  end

  test "updates existing observation when code matches within assessment" do
    patient = Patient.create!(name: "John Doe", dob: Date.new(1985, 3, 15), sex_at_birth: "Male")
    assessment = patient.assessments.create!(reference: "REF-2024-001", date: "2025-01-01")
    assessment.observations.create!(code: "8480-6", name: "Blood Pressure (Systolic)", value: 100.0, units: "mmHg")

    content = <<~HL7
      John Doe|1985-03-15|M|REF-2024-001
      8480-6|120|mmHg
    HL7
    LabResultImporter.new(content).perform

    assessment.reload
    obs = assessment.observations.find_by(code: "8480-6")
    assert obs
    assert_equal 120.0, obs.value
    assert_equal "mmHg", obs.units
    assert_equal 1, assessment.observations.count
  end

  test "raises ParseError for unknown LOINC code and stops import" do
    content = <<~HL7
      Jane Smith|1990-07-22|F|REF-2024-002
      2708-6|98|%
      9999-9|ignored|units
      8302-2|165|cm
    HL7

    error = assert_raises(LabResultImporter::ParseError) do
      LabResultImporter.new(content).perform
    end
    assert_match(/Unknown LOINC code: 9999-9/, error.message)

    # Import stopped before any data was persisted
    assert_equal 0, Patient.where(name: "Jane Smith").count
  end

  test "raises ParseError for invalid date of birth" do
    content = <<~HL7
      John Doe|not-a-date|M|REF-2024-001
      8480-6|120|mmHg
    HL7

    error = assert_raises(LabResultImporter::ParseError) do
      LabResultImporter.new(content).perform
    end
    assert_match(/Invalid date/, error.message)
  end

  test "raises ParseError for non-numeric observation value" do
    content = <<~HL7
      John Doe|1985-03-15|M|REF-2024-001
      8480-6|not_a_number|mmHg
    HL7

    error = assert_raises(LabResultImporter::ParseError) do
      LabResultImporter.new(content).perform
    end
    assert_match(/Invalid observation value/, error.message)
  end

  test "ignores blank lines" do
    content = <<~HL7

      John Doe|1985-03-15|M|REF-2024-001

      8480-6|120|mmHg

    HL7
    LabResultImporter.new(content).perform

    assert_equal 1, Patient.count
    assert_equal 1, Patient.first.assessments.first.observations.count
  end
end
