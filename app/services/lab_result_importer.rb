# frozen_string_literal: true

class LabResultImporter
  class ParseError < StandardError; end

  # HL7 uses M/F; app stores Male/Female
  SEX_AT_BIRTH_MAP = { "M" => "Male", "F" => "Female" }.freeze

  def initialize(file_content)
    @file_content = file_content.to_s
  end

  def perform
    blocks = parse
    blocks.each { |block| import_block(block) }
  end

  private

  def parse
    blocks = []
    current = nil

    @file_content.each_line do |line|
      line = line.strip
      next if line.blank?

      parts = line.split("|").map(&:strip)

      if parts.size == 4
        # Patient header: name|dob|sex_at_birth|assessment_reference
        current = {
          patient_name: parts[0],
          patient_dob: parts[1],
          patient_sex_at_birth: parts[2],
          assessment_reference: parts[3],
          observations: []
        }
        blocks << current
      elsif parts.size == 3 && current
        # Observation line: code|value|units
        code, value, units = parts
        raise ParseError, "Unknown LOINC code: #{code}" unless LOINC_DESCRIPTIONS.key?(code)

        current[:observations] << { code:, value:, units: }
      end
    end

    blocks
  end

  def import_block(block)
    patient = find_or_create_patient(
      name: block[:patient_name],
      dob: parse_dob(block[:patient_dob]),
      sex_at_birth: normalize_sex_at_birth(block[:patient_sex_at_birth])
    )
    assessment = find_or_create_assessment(patient:, reference: block[:assessment_reference])

    block[:observations].each do |obs|
      find_or_update_observation(assessment:, code: obs[:code], value: obs[:value], units: obs[:units])
    end
  end

  def parse_dob(dob_str)
    Date.parse(dob_str)
  rescue ArgumentError
    raise ParseError, "Invalid date: #{dob_str}"
  end

  def normalize_sex_at_birth(value)
    SEX_AT_BIRTH_MAP[value.to_s.upcase] || value.to_s
  end

  def find_or_create_patient(name:, dob:, sex_at_birth:)
    Patient.find_or_initialize_by(name:, dob:, sex_at_birth:).tap do |p|
      p.assign_attributes(name:, dob:, sex_at_birth:)
      p.save!
    end
  end

  def find_or_create_assessment(patient:, reference:)
    assessment = patient.assessments.where(reference:).first
    if assessment
      assessment
    else
      patient.assessments.create!(reference:, date: Date.current.to_s)
    end
  end

  def find_or_update_observation(assessment:, code:, value:, units:)
    numeric_value = begin
      Float(value)
    rescue ArgumentError, TypeError
      raise ParseError, "Invalid observation value: #{value} for code #{code}"
    end

    obs = assessment.observations.where(code:).first
    name = LOINC_DESCRIPTIONS[code]

    if obs
      obs.update!(value: numeric_value, units:)
      assessment.save!
    else
      assessment.observations.create!(code:, name:, value: numeric_value, units:)
    end
  end
end
