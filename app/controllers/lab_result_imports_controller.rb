class LabResultImportsController < ApplicationController
  PER_PAGE = 10
  MAX_FILE_SIZE = 250.kilobytes

  def index
    page = params[:page].to_i
    page = 1 if page < 1

    @lab_result_imports = LabResultImport.recent.skip((page - 1) * PER_PAGE).limit(PER_PAGE)
    @total_count = LabResultImport.count
    @current_page = page
    @total_pages = [ (@total_count / PER_PAGE.to_f).ceil, 1 ].max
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

    if file.size > MAX_FILE_SIZE
      @lab_result_import = LabResultImport.new
      flash.now[:alert] = "File must be under 250KB."
      return render :new, status: :unprocessable_entity
    end

    @lab_result_import = LabResultImport.new(
      original_filename: file.original_filename,
      file_content: file.read.force_encoding(Encoding::UTF_8),
      status: "pending"
    )

    if @lab_result_import.save
      LabResultImportJob.perform_later(@lab_result_import.id.to_s)
      redirect_to lab_result_import_path(@lab_result_import)
    else
      render :new, status: :unprocessable_entity
    end
  end

  def show
    @lab_result_import = LabResultImport.find(params[:id])
  end
end
