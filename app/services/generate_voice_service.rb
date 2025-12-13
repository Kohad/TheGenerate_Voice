class GenerateVoiceService
  def initialize(voice_generation:)
    @record = voice_generation
  end

  # returns { success: true, url: "...", provider:, record: }
  def call
    @record.update!(status: :processing)

    # try ElevenLabs
    eleven = ElevenlabsTtsService.new(text: @record.text, voice_id: @record.voice_id)
    res = eleven.generate!

    if res[:success]
      attach_file(res)
      @record.update!(status: :done, provider: res[:provider])
      return { success: true, url: audio_url, provider: res[:provider], record: @record }
    end

    # fallback
    fallback = FallbackTtsService.new(text: @record.text)
    res2 = fallback.generate!
    if res2[:success]
      attach_file(res2)
      @record.update!(status: :done, provider: res2[:provider])
      return { success: true, url: audio_url, provider: res2[:provider], record: @record }
    end

    @record.update!(status: :failed, error: "#{res[:error]}; fallback: #{res2[:error]}")
    { success: false, error: @record.error }
  rescue => e
    @record.update!(status: :failed, error: e.message)
    { success: false, error: e.message }
  end

  private

  def attach_file(res_hash)
    io = res_hash[:io]
    filename = res_hash[:filename] || "voice_#{Time.now.to_i}.mp3"
    content_type = res_hash[:content_type] || "audio/mpeg"
    @record.audio.attach(io: io, filename: filename, content_type: content_type)
    # if io is a Tempfile we should close it after attaching
    io.close if io.respond_to?(:close)
  end

  def audio_url
    # prefer ActiveStorage service_url for the blob (signed by default) or Cloudinary public URL
    # Use url_for in controller context; here we can get Cloudinary URL via service if needed.
    Rails.application.routes.url_helpers.rails_blob_url(@record.audio, only_path: false) if @record.audio.attached?
  end
end
