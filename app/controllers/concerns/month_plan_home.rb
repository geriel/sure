# What the home shows above the widgets: the month's plan, the ring beside it,
# the bills coming up and the latest transactions.
module MonthPlanHome
  extend ActiveSupport::Concern

  included do
    include BudgetOwnership
  end

  UPCOMING_BILLS_LIMIT = 5
  UPCOMING_BILLS_WINDOW = 45
  # Older than this, a bill nobody settled is the Bills page's business.
  OVERDUE_BILLS_WINDOW = 30
  RECENT_TRANSACTIONS_LIMIT = 6

  private
    def load_month_plan_home
      budget = resolve_budget(plan_month_start)
      return unless budget

      @plan_budget = budget
      @month_plan = Budget::MonthPlan.new(budget)
      @plan_editable = budget.editable_by?(Current.user)
      @plan_source_budget = budget.most_recent_initialized_budget unless budget.initialized?
      @plan_switch_options = budget_switch_options(budget)
      @upcoming_bills = upcoming_bills
      @recent_entries = recent_entries
    end

    # The month in the URL, or the current one when it is missing, malformed or
    # outside the months a budget can have.
    def plan_month_start
      date = Budget.param_to_date(params[:plan_month].to_s, family: Current.family)
      Budget.budget_date_valid?(date, family: Current.family) ? date : Date.current
    rescue Date::Error
      Date.current
    end

    # nil when the user has no Bills page to go on to, so the card is left out
    # instead of showing an empty list.
    def upcoming_bills
      return if !preview_features_enabled? || Current.family.recurring_transactions_disabled?

      today = Date.current
      occurrences = RecurringOccurrence
        .open_bills_due(
          Current.family,
          (today - OVERDUE_BILLS_WINDOW)..(today + UPCOMING_BILLS_WINDOW),
          series: RecurringTransaction.active.accessible_by(Current.user)
        )
        .sort_by(&:effective_due_on)
        .first(UPCOMING_BILLS_LIMIT)
      ActiveRecord::Associations::Preloader.new(
        records: occurrences,
        associations: { recurring_transaction: { merchant: { logo_attachment: :blob } } }
      ).call
      occurrences
    end

    def recent_entries
      Current.family.entries
        .where(account_id: Current.user.accessible_accounts.visible.select(:id))
        .where(entryable_type: "Transaction", excluded: false)
        .where(date: ..Date.current)
        .reverse_chronological
        .includes(:account, entryable: [ :category, :transfer_as_inflow, :transfer_as_outflow ])
        .limit(RECENT_TRANSACTIONS_LIMIT)
        .to_a
    end
end
