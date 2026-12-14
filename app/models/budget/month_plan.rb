# The month's budget as the home reads it: one line per category with how it is
# pacing, and the totals around them. Every amount comes from Budget and
# BudgetCategory, so the home and the budget page always agree.
class Budget::MonthPlan
  # How far ahead of the calendar a category may run before it is called ahead.
  PACE_TOLERANCE = 1.15

  # Share of a goal taken by bills from which the category counts as a fixed
  # cost: rent leaves on one day, so comparing it with the month's pace says
  # nothing.
  FIXED_SHARE = 0.8

  Row = Data.define(:budget_category, :status) do
    delegate :category, :rolled_over?, to: :budget_category

    def spent_money = budget_category.actual_spending_money
    def goal_money = Money.new(budget_category.display_budgeted_spending, budget_category.currency)
    def carried_money = Money.new(budget_category.display_rolled_over_amount, budget_category.currency)
    def remaining_money = budget_category.available_to_spend_money
    def percent = budget_category.percent_of_budget_spent.to_f
    def goal? = budget_category.budgeted?
    def over? = status == :over
    def uncategorized? = budget_category.category_id.nil?
  end

  attr_reader :budget, :today

  def initialize(budget, today: Date.current)
    @budget = budget
    @today = today
  end

  # Largest goals first. Categories with neither a goal nor spending stay on
  # the budget page, where goals are handed out.
  def rows
    @rows ||= [ *budget.budget_categories.reject(&:subcategory?), uncategorized_line ].compact
      .select { |line| line.budgeted? || line.actual_spending.positive? }
      .sort_by { |line| [ -line.display_budgeted_spending.to_d, -line.actual_spending.to_d, line.category.name.to_s ] }
      .map { |line| Row.new(budget_category: line, status: status_of(line)) }
  end

  def current? = today.between?(budget.start_date, budget.end_date)
  def past? = budget.end_date < today
  def future? = budget.start_date > today

  # Where today falls in the period, as a share of its days. nil outside it.
  def today_percent
    return unless current?

    (days_elapsed * 100.0 / days_total).round(2)
  end

  def days_total = (budget.end_date - budget.start_date).to_i + 1

  def planned_money = budget.budgeted_spending_money
  def spent_money = budget.actual_spending_money
  def remaining_money = budget.available_to_spend_money
  def over? = budget.available_to_spend.negative?
  def percent_spent = budget.percent_of_budget_spent.to_f

  # What can still go out each day, today included, without passing the plan.
  def daily_allowance_money
    return if past? || over?

    days = future? ? days_total : (budget.end_date - today).to_i + 1
    remaining_money / days
  end

  # A month that ended is measured by what came in. A month under way or ahead
  # is measured by the income expected for it, when the user declared one.
  def income_expected? = !past? && budget.expected_income.to_d.positive?
  def income_money = income_expected? ? budget.expected_income_money : budget.actual_income_money
  def planned_balance_money = income_money - planned_money

  def savings_rate
    return unless income_money.amount.positive?

    (planned_balance_money.amount / income_money.amount * 100).to_f.round(1)
  end

  # How much the category goals add up to beyond the plan; nil when they fit.
  def overallocated_money
    excess = budget.available_to_allocate
    Money.new(-excess, budget.currency) if excess.negative?
  end

  # The category worth a sentence: the one furthest past its goal, else the one
  # that used most of its goal among those running ahead of the month.
  def spotlight
    over = rows.select { |row| row.over? && row.goal? }.min_by { |row| row.remaining_money.amount }
    over || rows.select { |row| row.status == :ahead }.max_by(&:percent)
  end

  private
    def days_elapsed = (today - budget.start_date).to_i + 1

    def uncategorized_line
      line = budget.uncategorized_budget_category
      line if line.actual_spending.positive?
    end

    def status_of(line)
      return :no_goal unless line.budgeted?
      return :over if line.over_budget?
      return :not_started if future?
      return :within if past?
      return :fixed if fixed?(line)

      line.percent_of_budget_spent.to_f > today_percent * PACE_TOLERANCE ? :ahead : :on_track
    end

    def fixed?(line)
      line.bills_paid.to_d + line.bills_reserved.amount >= line.display_budgeted_spending.to_d * FIXED_SHARE
    end
end
