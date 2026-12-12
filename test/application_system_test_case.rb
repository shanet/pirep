require 'test_helper'

# Chrome 158 rejects the `*` origin Capybara uses to clear storage when resetting sessions so clear all cookies and the app server's
# storage instead. This can be removed once Capybara has a fix for it: https://github.com/teamcapybara/capybara/issues/2865
if Gem::Version.new(Capybara::VERSION) > Gem::Version.new('3.40.0')
  raise('Check if https://github.com/teamcapybara/capybara/issues/2865 is fixed and remove this workaround if so')
end

module ChromeDriverClearStorageWorkaround
  def execute_cdp(command, params={})
    if command == 'Storage.clearDataForOrigin' && params[:origin] == '*'
      super('Network.clearBrowserCookies')

      server = Capybara.current_session.server
      return unless server

      params = params.merge(origin: server.base_url)
    end

    super
  end
end

require 'capybara/selenium/driver'
require 'capybara/selenium/driver_specializations/chrome_driver'
Capybara::Selenium::Driver::ChromeDriver.prepend(ChromeDriverClearStorageWorkaround)

class ApplicationSystemTestCase < ActionDispatch::SystemTestCase
  # Disable parallel execution for system tests to avoid resource contention
  parallelize(workers: 1)

  driver = (ENV['HEADLESS'] == 'false' ? :chrome : :headless_chrome)

  driven_by :selenium, using: driver, screen_size: [1400, 1400] do |options|
    # Enable WebGL for Mapbox
    if ENV['CI']
      # On CI without GPU, use SwiftShader for software WebGL rendering
      options.add_argument('--disable-gpu')
      options.add_argument('--use-angle=swiftshader')
      options.add_argument('--ignore-gpu-blocklist')
    else
      options.add_argument('--use-gl')
    end

    # Specifying prefers-reduced-motion tells Mapbox to disable fly-to animations which is useful for tests because it eliminates
    # the need for sleep statements to wait for these animations to complete since it's all done within a canvas element.
    options.add_argument('--force-prefers-reduced-motion')

    # Support Wayland if being used (`auto` should detect it, well, automatically, but this seems to cause CI failures)
    options.add_argument('--ozone-platform-hint=auto') if ENV['XDG_SESSION_TYPE'] == 'wayland'
  end

  # CI on GitHub actions runs wayyyyyyy slower due to lack of GPU acceleration and Mapbox needing WebGL so give it more time before failing a test
  Capybara.default_max_wait_time = 30 if ENV['CI']

  # We'll get far fewer flakes without animations
  Capybara.disable_animation = true

  # Silence some annoying "Capybara starting Puma..." while running tests
  Capybara.server = :puma, {Silent: true}

  def wait_for_map_ready(id='map')
    # Once the map is fully ready to use it will populate a data attribute
    find("##{id}[data-ready=\"true\"]", wait: 60)
  rescue Capybara::ElementNotFound => error
    # Something may have prevented Mapbox from initalizing, it would he helpful to print the browser logs in this case
    warn page.driver.browser.logs.get(:browser)
    raise error
  end

  def sign_in(user, controller: :map)
    user = (user.is_a?(Users::User) ? user : create(user)) # rubocop:disable Rails/SaveBang

    case controller
      when :map
        visit root_path
        find_by_id('hamburger-icon').click
        assert_selector '#hamburger-menu', visible: :visible
        click_link_or_button 'Log In / Register'
      when :sessions
        visit new_user_session_path
      else
        flunk 'Unknown sign-in controller type'
    end

    fill_in 'user_email', with: user.email
    fill_in 'user_password', with: user.password
    click_link_or_button 'Log in'

    # If an admin check that we're on the manage dashboard
    if user.is_a? Users::Admin
      # Wait for redirect to manage dashboard
      assert_selector '.navbar', text: 'Logout'
    else
      # Wait for login to complete by checking for Account link
      assert_selector '.navigation', text: (user.name.presence || 'Account')
      find_by_id('hamburger-icon').click
      assert_selector '#hamburger-menu', text: 'Logout'
    end
  end
end
