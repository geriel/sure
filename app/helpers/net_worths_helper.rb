module NetWorthsHelper
  # The card's ranges, shortest first, and the period behind each.
  NET_WORTH_RANGES = {
    "month" => "last_30_days",
    "quarter" => "last_90_days",
    "year" => "last_365_days",
    "all" => "all_time"
  }.freeze
  DEFAULT_NET_WORTH_RANGE = "year"

  def net_worth_period(range)
    Period.from_key(NET_WORTH_RANGES.fetch(range))
  end
end
