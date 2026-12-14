module MonthPlansHelper
  def month_plan_day_label(date)
    case date
    when Date.current then t("pages.dashboard.month_plan.today")
    when Date.yesterday then t("pages.dashboard.month_plan.yesterday")
    else l(date, format: date.year == Date.current.year ? :short : :long)
    end
  end
end
