class VoiceGeneration < ApplicationRecord
  has_one_attached :audio

  validates :text, presence: true

  enum :status, {
    queued: "queued",
    processing: "processing",
    done: "done",
    failed: "failed"
  }
end
