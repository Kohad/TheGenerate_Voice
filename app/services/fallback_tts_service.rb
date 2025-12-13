class FallbackTtsService
  # Uses `espeak` or `say` depending on availability.
  # Returns { success: true, io: File, filename:, content_type:, provider: "espeak" } or { success: false, error: ... }

  def initialize(text:)
    @text = text
    @cmd = ENV.fetch("FALLBACK_TTS_COMMAND", nil) # e.g., "espeak" or "say"
  end

  def available_command
    return @cmd if @cmd && system("which #{@cmd} > /dev/null 2>&1")
    return "espeak" if system("which espeak > /dev/null 2>&1")
    return "say" if system("which say > /dev/null 2>&1")
    nil
  end

  def generate!
    cmd = available_command
    return { success: false, error: "No fallback TTS (espeak or say) found. Install espeak or set FALLBACK_TTS_COMMAND." } unless cmd

    tmp = Tempfile.new(["fallback_voice", ".wav"])
    tmp.close

    if cmd == "espeak"
      # espeak -> wav output: `espeak -w out.wav "Hello"`
      system("espeak -w #{tmp.path.shellescape} #{@text.to_s.shellescape}")
    elsif cmd == "say"
      # macOS 'say' to wav: say -o out.aiff --data-format=LEF32@22050 "Hello" ; convert with afconvert or sox
      # For simplicity create aiff then convert (if 'afconvert' exists)
      aiff = "#{tmp.path}.aiff"
      system("say -o #{aiff.shellescape} #{Shellwords.escape(@text.to_s)}")
      if system("which afconvert > /dev/null 2>&1")
        system("afconvert -f AIFF -d LEI16@44100 #{aiff.shellescape} #{tmp.path.shellescape}")
        File.delete(aiff) if File.exist?(aiff)
      else
        # Try to attach aiff directly
        FileUtils.mv(aiff, tmp.path)
      end
    else
      return { success: false, error: "Unsupported fallback command #{cmd}" }
    end

    if File.size?(tmp.path)
      return { success: true, io: File.open(tmp.path, "rb"), filename: "fallback_#{Time.now.to_i}.wav", content_type: "audio/wav", provider: "fallback" }
    else
      return { success: false, error: "Fallback TTS failed to generate audio" }
    end
  rescue => e
    { success: false, error: e.message }
  end
end
