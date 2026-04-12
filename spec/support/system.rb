require "turbo/system_test_helper"

RSpec.configure do |config|
  config.include Turbo::SystemTestHelper, type: :system

  config.before(:each, type: :system) do
    driven_by(:rack_test)
  end

  config.before(:each, type: :system, js: true) do
    driven_by(:selenium, using: :headless_chrome, screen_size: [ 1440, 1080 ])
  end
end
