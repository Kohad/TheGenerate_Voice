class GenerateVoiceJob
  include Sidekiq::Worker

  def perform(id)
    record = VoiceGeneration.find(id)
    record.update!(status: :processing)

    result = GenerateVoiceService
               .new(voice_generation: record)
               .call

    if result[:success]
      record.update!(status: :done, provider: result[:provider])
    else
      record.update!(status: :failed, error: result[:error])
    end
  rescue => e
    record&.update(status: :failed, error: e.message)
    raise e
  end
end
