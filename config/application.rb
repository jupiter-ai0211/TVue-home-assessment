require_relative "boot"

require "rails/all"

# Require the gems listed in Gemfile, including any gems
# you've limited to :test, :development, or :production.
Bundler.require(*Rails.groups)

module JobTracker
  class Application < Rails::Application
    # Initialize configuration defaults for originally generated Rails version.
    config.load_defaults 8.1

    # Please, add to the `ignore` list any other `lib` subdirectories that do
    # not contain `.rb` files, or that should not be reloaded or eager loaded.
    # Common ones are `templates`, `generators`, or `middleware`, for example.
    config.autoload_lib(ignore: %w[assets tasks])

    # Configuration for the application, engines, and railties goes here.
    #
    # These settings can be overridden in specific environments using the files
    # in config/environments, which are processed later.
    #
    # The business works in one place, so the whole app runs in its local time.
    config.time_zone = ENV.fetch("APP_TIME_ZONE", "Eastern Time (US & Canada)")
    config.x.company_name = ENV.fetch("COMPANY_NAME", "Northside Home Services")
    config.x.company_phone = ENV.fetch("COMPANY_PHONE", "(555) 010-2000")
    # config.eager_load_paths << Rails.root.join("extras")
  end
end
