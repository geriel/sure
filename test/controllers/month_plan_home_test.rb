require "test_helper"

# The home's month plan, net worth card, ring, bills and latest transactions.
class MonthPlanHomeTest < ActionDispatch::IntegrationTest
  include EntriesTestHelper

  setup do
    sign_in @user = users(:family_admin)
    @family = @user.family
    @budget = budgets(:one)
    @category = @family.categories.create!(name: "Plan groceries", color: "#4da568", lucide_icon: "shopping-cart")
    @line = @budget.budget_categories.create!(category: @category, budgeted_spending: 600, currency: "USD")
    create_transaction(name: "Market run", amount: 120, category: @category)
  end

  test "the plan lists the month's categories with a field for each goal" do
    get root_path

    assert_response :ok
    assert_select "h1", text: I18n.t("pages.dashboard.month_plan.title")
    assert_select "li[data-controller='plan-goal']", text: /Plan groceries/
    assert_select "form[action='#{budget_budget_category_path(@budget, @line)}'][hidden] input[name='return_to'][value='home']"
  end

  test "another month opens from the URL and travels with the dashboard's links" do
    next_month = @budget.next_budget_param
    get root_path(plan_month: next_month)

    assert_response :ok
    assert_select "a[href='#{root_path}']", text: I18n.t("pages.dashboard.month_plan.header.this_month")
    assert_select "a[href='#{root_path(customize: true, plan_month: next_month)}']"
  end

  test "a malformed or impossible month shows the current one" do
    [ "nope", "jan-1900", "13-2026" ].each do |param|
      get root_path(plan_month: param)

      assert_response :ok
      assert_select "a", text: I18n.t("pages.dashboard.month_plan.header.this_month"), count: 0
    end
  end

  test "a month without a plan invites to create one" do
    @budget.update!(budgeted_spending: nil)

    get root_path

    assert_response :ok
    assert_select "a[href='#{edit_budget_path(@budget)}']"
    assert_select "li[data-controller='plan-goal']", count: 0
  end

  test "a budget shared for reading has no goal fields" do
    owner = users(:family_member)
    @family.update!(personal_budgets: true)
    BudgetShare.create!(owner: owner, viewer: @user, permission: "read_only")
    shared = Budget.find_or_bootstrap(@family, start_date: Date.current, user: owner)
    shared.update!(budgeted_spending: 1000)
    shared.budget_categories.find_by!(category: @category).update!(budgeted_spending: 200)

    get root_path(owner: owner.id)

    assert_response :ok
    assert_select "li", text: /Plan groceries/
    assert_select "li[data-controller='plan-goal'] form", count: 0
  end

  test "someone else's unshared budget is never shown" do
    owner = users(:family_member)
    @family.update!(personal_budgets: true)
    theirs = Budget.find_or_bootstrap(@family, start_date: Date.current, user: owner)
    theirs.update!(budgeted_spending: 98_765)

    get root_path(owner: owner.id)

    assert_response :ok
    assert_no_match(/98[.,]765/, response.body)
  end

  test "the net worth card opens folded for whoever folded it" do
    get root_path
    assert_select ".net-worth-card:not([data-collapsed]) button[aria-expanded='true']"

    @user.update_layout_preferences("net_worth_card_hidden" => "true")
    get root_path
    assert_select ".net-worth-card[data-collapsed] button[aria-expanded='false']"
  end

  test "upcoming bills show only to those who have the bills page" do
    title = I18n.t("pages.dashboard.month_plan.upcoming_bills.title")
    @user.update!(preferences: (@user.preferences || {}).merge("preview_features_enabled" => true))

    get root_path
    assert_select "h2", text: title

    @family.update!(recurring_transactions_disabled: true)
    get root_path
    assert_select "h2", text: title, count: 0
  end

  test "latest transactions leave out accounts the user cannot see" do
    hidden = @family.accounts.create!(name: "Private", balance: 0, currency: "USD", accountable: Depository.new, owner: users(:family_member))
    hidden.account_shares.where(user: @user).destroy_all
    create_transaction(name: "Secret purchase", amount: 5, account: hidden)

    get root_path

    assert_select "section[aria-labelledby='recent-entries-title']", text: /Market run/
    assert_select "section[aria-labelledby='recent-entries-title']", text: /Secret purchase/, count: 0
  end

  test "without accounts the home keeps its first steps and shows no plan" do
    @family.accounts.destroy_all

    get root_path

    assert_response :ok
    assert_select "h1", text: /#{@user.first_name}/
    assert_select ".net-worth-card", count: 0
  end
end
