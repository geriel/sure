require "test_helper"

class Budget::MonthPlanTest < ActiveSupport::TestCase
  include EntriesTestHelper

  # Day 10 of a 30-day month: a third of it has gone by.
  TODAY = Date.new(2026, 6, 10)

  setup do
    travel_to TODAY.noon
    @family = families(:empty)
    @account = @family.accounts.create!(name: "Checking", balance: 10_000, currency: "USD", accountable: Depository.new)
    @budget = @family.budgets.create!(
      start_date: Date.new(2026, 6, 1), end_date: Date.new(2026, 6, 30),
      budgeted_spending: 3000, expected_income: 5000, currency: "USD"
    )
  end

  test "a category is called ahead only when it runs past the month's pace" do
    ahead = plan_category("Restaurants", goal: 300, spent: 150)
    on_track = plan_category("Transport", goal: 300, spent: 90)

    assert_equal :ahead, status_of(ahead)
    assert_equal :on_track, status_of(on_track)
  end

  test "spending past the goal is over whatever the pace" do
    over = plan_category("Restaurants", goal: 100, spent: 130)

    assert_equal :over, status_of(over)
    assert_equal over, plan.spotlight.category
  end

  test "spending without a goal says so, and categories with neither are left out" do
    no_goal = plan_category("Gifts", goal: 0, spent: 20)
    plan_category("Pets", goal: 0, spent: 0)

    assert_equal :no_goal, status_of(no_goal)
    assert_equal [ no_goal ], plan.rows.map(&:category)
  end

  test "spending outside every category gets its own line" do
    create_transaction(account: @account, amount: 40, date: TODAY, name: "Loose")

    row = plan.rows.sole
    assert row.uncategorized?
    assert_equal 40, row.spent_money.amount
  end

  test "a category made of bills is a fixed cost, not one running ahead" do
    rent = plan_category("Rent", goal: 1000, spent: 950)
    BudgetCategory.any_instance.stubs(:bills_paid).returns(950)

    assert_equal :fixed, status_of(rent)
  end

  test "lines follow the size of their goals" do
    small = plan_category("Transport", goal: 100, spent: 0)
    large = plan_category("Rent", goal: 900, spent: 0)

    assert_equal [ large, small ], plan.rows.map(&:category)
  end

  test "today falls where the month is, and what is left is split over the days to go" do
    plan_category("Groceries", goal: 900, spent: 900)

    assert_in_delta 33.33, plan.today_percent
    # 2,100 over days 10 to 30.
    assert_equal 100, plan.daily_allowance_money.amount
  end

  test "a finished month has no today and no daily allowance, and counts what came in" do
    category = plan_category("Groceries", goal: 900, spent: 400)
    create_transaction(account: @account, amount: -4000, date: TODAY, name: "Salary")
    past = plan(today: Date.new(2026, 7, 2))

    assert_nil past.today_percent
    assert_nil past.daily_allowance_money
    assert_not past.income_expected?
    assert_equal 4000, past.income_money.amount
    assert_equal :within, past.rows.find { |row| row.category == category }.status
  end

  test "a month ahead has not started" do
    category = plan_category("Groceries", goal: 900, spent: 0)
    future = plan(today: Date.new(2026, 5, 20))

    assert_equal :not_started, future.rows.find { |row| row.category == category }.status
    assert_equal 100, future.daily_allowance_money.amount
  end

  test "the planned balance and savings rate come from the expected income" do
    assert_equal 2000, plan.planned_balance_money.amount
    assert_equal 40.0, plan.savings_rate
  end

  test "no income gives no savings rate instead of a division by zero" do
    @budget.update!(expected_income: 0)

    assert_not plan.income_expected?
    assert_nil plan.savings_rate
  end

  test "goals past the plan are reported, goals inside it are not" do
    assert_nil plan.overallocated_money

    plan_category("Rent", goal: 3200, spent: 0)
    assert_equal 200, plan.overallocated_money.amount
  end

  private
    def plan(today: TODAY)
      Budget::MonthPlan.new(Budget.find(@budget.id), today: today)
    end

    def status_of(category)
      plan.rows.find { |row| row.category == category }.status
    end

    def plan_category(name, goal:, spent:)
      @family.categories.create!(name: name, color: "#4da568", lucide_icon: "shapes").tap do |category|
        @budget.budget_categories.create!(category: category, budgeted_spending: goal, currency: "USD")
        create_transaction(account: @account, amount: spent, date: TODAY, name: name, category: category) if spent.positive?
      end
    end
end
