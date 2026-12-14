require "application_system_test_case"

# The home's plan edited in place, and the two things a user can put away: the
# net worth card and the main menu.
class MonthPlanHomeSystemTest < ApplicationSystemTestCase
  NAV = "[data-app-layout-target='nav']"
  NET_WORTH_CARD = "[data-app-layout-target='netWorthCard']"

  setup do
    @user = users(:family_admin)
    category = @user.family.categories.create!(name: "Plan groceries", color: "#4da568", lucide_icon: "shopping-cart")
    @line = budgets(:one).budget_categories.create!(category: category, budgeted_spending: 600, currency: "USD")
    sign_in @user
  end

  test "a goal is edited in its row, and saving keeps the user on the home" do
    within plan_row do
      click_button edit_label
      find("input[type='number']").set("750")
      click_button I18n.t("pages.dashboard.month_plan.row.save_goal", name: "Plan groceries")
    end

    assert_selector "li[data-controller='plan-goal']", text: "$750"
    assert_current_path root_path
    assert_equal 750, @line.reload.budgeted_spending
  end

  test "escape puts the goal back without saving it" do
    within plan_row do
      click_button edit_label
      find("input[type='number']").set("750").send_keys(:escape)

      assert_no_selector "input[type='number']"
      assert_text "$600"
    end
    assert_equal 600, @line.reload.budgeted_spending
  end

  test "the net worth card folds without its figure and stays folded on the next visit" do
    add_csrf_meta
    assert_selector "#{NET_WORTH_CARD} #net-worth-body", visible: true
    find("#{NET_WORTH_CARD} button[aria-controls='net-worth-body']").click

    assert_selector "#{NET_WORTH_CARD}[data-collapsed] button[aria-expanded='false']"
    wait_until { @user.reload.net_worth_card_hidden? }
    assert @user.net_worth_card_hidden?
    visit root_path
    assert_selector "#{NET_WORTH_CARD}[data-collapsed]"
  end

  test "the main menu hides, stays hidden on the next page and comes back" do
    add_csrf_meta
    find("#{NAV} [data-action='app-layout#toggleNav']").click

    assert_no_selector NAV
    wait_until { @user.reload.nav_hidden? }
    assert @user.nav_hidden?
    visit transactions_path
    assert_no_selector NAV

    add_csrf_meta
    find("[data-app-layout-target='navShow'] button").click
    assert_selector NAV
    wait_until { !@user.reload.nav_hidden? }
    assert_not @user.nav_hidden?
  end

  private
    def plan_row
      find("li[data-controller='plan-goal']", text: "Plan groceries")
    end

    def edit_label
      I18n.t("pages.dashboard.month_plan.row.edit_goal", name: "Plan groceries")
    end

    # The toggles save the preference with a fetch that needs it, and the test
    # layout has no csrf meta tag.
    def add_csrf_meta
      page.execute_script(%(if (!document.querySelector("[name='csrf-token']")) { const m = document.createElement("meta"); m.name = "csrf-token"; m.content = "test"; document.head.append(m) }))
    end
end
