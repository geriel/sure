require "test_helper"

class NetWorthsControllerTest < ActionDispatch::IntegrationTest
  setup do
    sign_in @user = users(:family_admin)
  end

  test "renders the chosen range inside the card's frame" do
    get dashboard_net_worth_path(range: "month"), headers: { "Turbo-Frame" => "net_worth_figures" }

    assert_response :ok
    assert_select "turbo-frame#net_worth_figures [data-controller='time-series-chart']"
    assert_select "a[aria-current='true'][href='#{dashboard_net_worth_path(range: "month")}']"
  end

  test "an unknown range falls back to the default one" do
    get dashboard_net_worth_path(range: "nope"), headers: { "Turbo-Frame" => "net_worth_figures" }

    assert_response :ok
    assert_select "a[aria-current='true'][href='#{dashboard_net_worth_path(range: NetWorthsHelper::DEFAULT_NET_WORTH_RANGE)}']"
  end

  test "choosing a range leaves the dashboard's own period alone" do
    assert_no_changes -> { @user.reload.default_period } do
      get dashboard_net_worth_path(range: "all"), headers: { "Turbo-Frame" => "net_worth_figures" }
    end
  end

  test "opened as a page it goes to the home" do
    get dashboard_net_worth_path

    assert_redirected_to root_path
  end

  test "requires a session" do
    sign_out
    get dashboard_net_worth_path

    assert_redirected_to new_session_path
  end

  private
    def sign_out
      delete session_path(@user.sessions.order(:created_at).last)
    end
end
