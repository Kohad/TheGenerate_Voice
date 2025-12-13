class TestJob < ApplicationJob
  queue_as :default

  def perform(name = "world")
    Rails.logger.info "[TestJob] running with: "+name.to_s
    # Create a simple artifact so you can verify the job ran
    File.open(Rails.root.join("tmp", "test_job.log"), "a") do |f|
      f.puts "#{Time.current.iso8601} - TestJob ran with: #{name}\n"
    end
  end
end
