class VoiceGenerationsController < ApplicationController
  skip_forgery_protection only: :create
  include Rails.application.routes.url_helpers

  # POST /generate_voice
  # params: { text: "Hello", voice_id: "21...", async: true/false }
  def create
    vg = VoiceGeneration.create!(text: params[:text], voice_id: params[:voice_id])
    if ActiveModel::Type::Boolean.new.cast(params[:async])
      GenerateVoiceJob.perform_async(vg.id)
      render json: { id: vg.id, status_url: voice_generation_url(vg) }, status: :accepted
    else
      result = GenerateVoiceService.new(voice_generation: vg).call
      if result[:success]
        render json: { url: result[:url], provider: result[:provider], id: vg.id }, status: :ok
      else
        render json: { error: result[:error] }, status: :unprocessable_entity
      end
    end
  rescue ActionController::ParameterMissing => e
    render json: { error: e.message }, status: :bad_request
  end

  def show
    vg = VoiceGeneration.find(params[:id])
    data = {
      id: vg.id,
      status: vg.status,
      provider: vg.provider,
      error: vg.error
    }
    if vg.audio.attached? && vg.done?
      data[:url] = rails_blob_url(vg.audio, only_path: false)
    end
    render json: data
  end
end
