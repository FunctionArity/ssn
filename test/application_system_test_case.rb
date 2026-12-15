require "test_helper"

class ApplicationSystemTestCase < ActionDispatch::SystemTestCase
  driven_by :selenium, using: :headless_chrome, screen_size: [ 1400, 1400 ]
end

# Monkey-patch to fix Capybara/Selenium CDP issue with invalid URL "*"
module Capybara::Selenium::Driver::ChromeDriver
  alias_method :original_reset!, :reset!

  def reset!
    begin
      original_reset!
    rescue Selenium::WebDriver::Error::InvalidArgumentError => e
      raise unless e.message.include?("* is not a valid URL")
      # Silently ignore this specific error that occurs during teardown
    end
  end
end
