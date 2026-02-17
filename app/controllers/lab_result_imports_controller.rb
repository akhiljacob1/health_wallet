class LabResultImportsController < ApplicationController
  def index
    @lab_result_imports = LabResultImport.recent
  end

  def new
    @lab_result_import = LabResultImport.new
  end

  def create
    file = params[:lab_result_import]&.dig(:file)
    unless file
      @lab_result_import = LabResultImport.new
      flash.now[:alert] = "Please select a file to upload."
      return render :new, status: :unprocessable_entity
    end

    @lab_result_import = LabResultImport.new(
      original_filename: file.original_filename,
      file_content: file.read.force_encoding(Encoding::UTF_8),
      status: "pending"
    )

    if @lab_result_import.save
      LabResultImportJob.perform_later(@lab_result_import.id.to_s)
      redirect_to lab_result_import_path(@lab_result_import), notice: "Lab results file uploaded. Import is processing."
    else
      render :new, status: :unprocessable_entity
    end
  end

  def show
    @lab_result_import = LabResultImport.find(params[:id])
  end
end
