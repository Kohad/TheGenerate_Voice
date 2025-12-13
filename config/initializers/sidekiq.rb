# Sidekiq configuration
# Reads Redis URL from ENV or Rails credentials and configures both client and server.
# Also sets Active Job to use Sidekiq as the queue adapter.

redis_url = ENV['REDIS_URL'] || Rails.application.credentials.dig(:redis, :url) || 'redis://localhost:6379/1'

Sidekiq.configure_server do |config|
  config.redis = { url: redis_url }
end

Sidekiq.configure_client do |config|
  config.redis = { url: redis_url }
end

# Ensure ActiveJob uses Sidekiq
Rails.application.config.active_job.queue_adapter = :sidekiq
