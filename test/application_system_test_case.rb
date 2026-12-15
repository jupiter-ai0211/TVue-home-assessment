require "test_helper"

# Chrome 158+ rejects Storage.clearDataForOrigin with origin "*". Capybara 3.40
# still sends that during reset!; this patch matches the upstream fix until a
# release ships it (https://github.com/teamcapybara/capybara/issues/2865).
module ChromeResetWithoutWildcard
  private
    def execute_cdp(cmd, params = {})
      return super unless cmd == "Storage.clearDataForOrigin" && params[:origin] == "*"

      super("Network.clearBrowserCookies")
      return unless params[:storageTypes].to_s.include?("local_storage")

      origin = begin
        uri = URI.parse(browser.current_url)
        "#{uri.scheme}://#{uri.host}:#{uri.port}" if uri.scheme&.start_with?("http")
      rescue URI::InvalidURIError
        nil
      end
      return if origin.blank?

      super(cmd, { origin: origin, storageTypes: "local_storage" })
    end
end
Capybara::Selenium::Driver::ChromeDriver.prepend(ChromeResetWithoutWildcard)

class ApplicationSystemTestCase < ActionDispatch::SystemTestCase
  driven_by :selenium, using: :headless_chrome, screen_size: [ 1400, 900 ]

  def sign_in_as(user)
    visit new_session_path
    fill_in "Email", with: user.email_address, wait: 5
    fill_in "Password", with: "password"
    click_button "Sign in"
    assert_no_current_path new_session_path, wait: 5
    assert_text user.first_name, wait: 5
  end
end
