require "faraday"
require "json"
class ElevenlabsTtsService
  ELEVEN_BASE = "https://api.elevenlabs.io/v1"

  def initialize(text:, voice_id: nil, model_id: "eleven_flash_v2_5")
    @text = text
    @voice_id = voice_id || ENV["ELEVENLABS_DEFAULT_VOICE_ID"]
    @api_key = ENV.fetch("ELEVENLABS_API_KEY")
    @model_id = model_id
  end

  # returns { success: true, io: File/Tempfile, filename:, content_type:, provider: "elevenlabs" }
  def generate!
    raise "Missing API key for ElevenLabs" unless @api_key
    raise "Missing voice_id" unless @voice_id

    conn = Faraday.new(url: ELEVEN_BASE) do |f|
      f.request :json
      f.response :logger # optional, for debugging
      f.adapter Faraday.default_adapter
    end

    endpoint = "/text-to-speech/#{@voice_id}"
    payload = {
      text: @text,
      model_id: @model_id,
      voice_settings: {
        stability: 0.4,
        similarity_boost: 0.75
      }
    }

    response = conn.post(endpoint) do |req|
      req.headers["xi-api-key"] = @api_key
      req.headers["Content-Type"] = "application/json"
      req.body = payload.to_json
    end

    if response.status == 200 || response.status == 201
      tmp = Tempfile.new(["voice", ".mp3"], binmode: true)
      tmp.write response.body
      tmp.rewind
      return { success: true, io: tmp, filename: "voice_#{Time.now.to_i}.mp3", content_type: response.headers['content-type'] || 'audio/mpeg', provider: "elevenlabs" }
    else
      err = "ElevenLabs error: #{response.status} - #{response.body}"
      return { success: false, error: err }
    end
  rescue StandardError => e
    return { success: false, error: e.message }
  end
end
