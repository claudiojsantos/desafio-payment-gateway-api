# frozen_string_literal: true

# Sidekiq Configuration
# Compatible with Redis 6.2.17+
# Manages background job processing with Redis

# Redis connection configuration (Redis 6.2.17 compatible)
redis_config = {
  url: ENV.fetch("REDIS_URL", "redis://localhost:6379/1"),
  # Network settings
  timeout: 5,           # Connection timeout (seconds)
  reconnect_attempts: 3, # Retry connection on failure
  # Pool settings
  pool_timeout: 5,
  # Redis 6.2 compatibility
  driver: :ruby         # Use ruby driver (compatible with Redis 6.2)
}

# Configure Sidekiq server (worker process)
Sidekiq.configure_server do |config|
  config.redis = redis_config

  # Server-specific settings
  config.average_scheduled_poll_interval = 15

  # Death handler for failed jobs (after all retries exhausted)
  config.death_handlers << lambda { |job, ex|
    Rails.logger.error(
      event: "sidekiq.job_dead",
      job_class: job["class"],
      jid: job["jid"],
      error: ex.class.name,
      message: ex.message
    )
  }
end

# Configure Sidekiq client (Rails app)
Sidekiq.configure_client do |config|
  config.redis = redis_config
end

# Configure job options
Sidekiq.default_job_options = {
  retry: 3,
  backtrace: 20,
  queue: :default
}

# Log configuration
Sidekiq.logger.level = Logger::INFO if Rails.env.production?

Rails.logger.info("Sidekiq configured with Redis: #{redis_config[:url]}")
