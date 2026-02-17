# frozen_string_literal: true

require "test_helper"

class LabResultImportTest < ActiveSupport::TestCase
  test "valid with required attributes" do
    import = LabResultImport.new(
      original_filename: "test.txt",
      file_content: "John Doe|1985-03-15|M|REF-001\n8480-6|120|mmHg"
    )
    assert import.valid?
  end

  test "invalid without original_filename" do
    import = LabResultImport.new(file_content: "content")
    assert_not import.valid?
    assert_includes import.errors[:original_filename], "can't be blank"
  end

  test "invalid without file_content on create" do
    import = LabResultImport.new(original_filename: "test.txt")
    assert_not import.valid?
    assert_includes import.errors[:file_content], "can't be blank"
  end

  test "invalid with status not in STATUSES" do
    import = LabResultImport.new(
      original_filename: "test.txt",
      file_content: "content",
      status: "invalid"
    )
    assert_not import.valid?
    assert_includes import.errors[:status], "is not included in the list"
  end

  test "status predicates" do
    import = LabResultImport.new(original_filename: "t.txt", file_content: "x", status: "pending")
    assert import.pending?
    assert_not import.completed?

    import.status = "processing"
    assert import.processing?

    import.status = "completed"
    assert import.completed?

    import.status = "failed"
    assert import.failed?
  end
end
