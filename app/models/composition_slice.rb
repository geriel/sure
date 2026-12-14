# One part of a whole, as the home's ring draws it: a category's share of the
# month, or a kind of account's share of what the family owns.
class CompositionSlice < Data.define(:key, :name, :amount, :color, :filter_value)
  # More arcs than this can't be told apart by color, so the smallest fold
  # into a single "other" slice.
  LIMIT = 6

  class << self
    def from_category_totals(totals)
      fold(totals.map { |total| for_category(total.category, total.total) })
    end

    def from_plan_rows(rows)
      fold(rows.map { |row| for_category(row.category, row.goal_money.amount) })
    end

    def from_account_groups(groups)
      fold(groups.map { |group| new(key: group.key, name: group.name, amount: group.total.to_d, color: group.color, filter_value: nil) })
    end

    private
      def for_category(category, amount)
        new(
          key: category.id || category.name.parameterize,
          name: category.display_name,
          amount: amount.to_d,
          color: category.color.presence || Category::UNCATEGORIZED_COLOR,
          filter_value: (category.filter_value unless category.other_investments?)
        )
      end

      def fold(slices)
        slices = slices.select { |slice| slice.amount.positive? }.sort_by { |slice| -slice.amount }
        return slices if slices.size <= LIMIT

        kept = slices.first(LIMIT - 1)
        rest = slices.drop(kept.size)
        kept << new(
          key: "rest",
          name: I18n.t("composition_slice.rest", count: rest.size),
          amount: rest.sum(&:amount),
          color: "var(--color-gray-400)",
          filter_value: nil
        )
      end
  end
end
