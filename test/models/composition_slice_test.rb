require "test_helper"

class CompositionSliceTest < ActiveSupport::TestCase
  Group = Struct.new(:key, :name, :total, :color)

  test "the largest come first and empty ones are left out" do
    slices = slices_for(10, 0, 30, -5)

    assert_equal [ 30, 10 ], slices.map(&:amount)
  end

  test "up to the limit every part keeps its own slice" do
    slices = slices_for(*1..CompositionSlice::LIMIT)

    assert_equal CompositionSlice::LIMIT, slices.size
    assert_not_includes slices.map(&:key), "rest"
  end

  test "past the limit the smallest fold into one, and the total stays the same" do
    amounts = (1..9).to_a
    slices = slices_for(*amounts)

    assert_equal CompositionSlice::LIMIT, slices.size
    assert_equal "rest", slices.last.key
    assert_equal amounts.sum, slices.sum(&:amount)
  end

  private
    def slices_for(*amounts)
      CompositionSlice.from_account_groups(amounts.each_with_index.map { |amount, i| Group.new("g#{i}", "Group #{i}", amount, "#123456") })
    end
end
