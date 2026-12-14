require "application_system_test_case"

# The head script applies the stored sidebar widths before the first paint,
# and sidebar_resize_controller applies them again once it connects; wherever
# the two disagree, the sidebars visibly jump after the page appears.
class SidebarWidthsTest < ApplicationSystemTestCase
  setup do
    sign_in users(:family_admin)
  end

  test "without the assistant the accounts column still applies its stored width" do
    users(:family_admin).family.update!(assistant_type: "mcp_only")
    page.driver.browser.manage.window.resize_to(1280, 900)
    visit root_path
    page.execute_script(%(localStorage.setItem("sure.sidebarWidth.left", "480"); localStorage.setItem("sure.sidebarWidth.right", "560")))

    visit root_path

    assert_nil page.evaluate_script(%(document.querySelector("[data-app-layout-target='rightSidebar']"))), "the layout leaves the right sidebar out"
    assert_equal kept_widths.first, before_paint_widths.first
    assert_equal "480px", before_paint_widths.first
  ensure
    page.execute_script(%(localStorage.removeItem("sure.sidebarWidth.left"); localStorage.removeItem("sure.sidebarWidth.right")))
  end

  test "the widths applied before the first paint are the ones the resize controller keeps" do
    users(:family_admin).update_layout_preferences("assistant_panel_open" => "true")
    page.driver.browser.manage.window.resize_to(1280, 900)
    visit root_path
    # Wider than either panel may be.
    page.execute_script(%(localStorage.setItem("sure.sidebarWidth.left", "900"); localStorage.setItem("sure.sidebarWidth.right", "900")))

    visit root_path

    assert page.evaluate_script(%(["leftSidebar", "rightSidebar"].every((target) => document.querySelector("[data-app-layout-target='" + target + "']").offsetWidth > 0))), "both panels open"
    assert_equal %w[480px 560px], kept_widths
    assert_equal kept_widths, before_paint_widths
  ensure
    page.execute_script(%(localStorage.removeItem("sure.sidebarWidth.left"); localStorage.removeItem("sure.sidebarWidth.right")))
  end

  # Hiding the menu or widening the window changes the room there is, not the
  # width the user chose.
  test "the accounts column keeps its width when the main menu is hidden" do
    page.driver.browser.manage.window.resize_to(1280, 900)
    visit root_path
    page.execute_script(%(localStorage.setItem("sure.sidebarWidth.left", "300")))
    users(:family_admin).update_layout_preferences("nav_hidden" => "true")

    visit root_path

    assert_no_selector "[data-app-layout-target='nav']"
    assert_equal "300px", kept_widths.first
    assert_equal kept_widths, before_paint_widths
  ensure
    page.execute_script(%(localStorage.removeItem("sure.sidebarWidth.left")))
  end

  test "a visit after a resize keeps the sidebar at its new width instead of sliding back to it" do
    page.driver.browser.manage.window.resize_to(1500, 1000)
    visit root_path
    find("[data-action*='sidebar-resize#keyLeft']").send_keys(:arrow_left, :arrow_left, :arrow_left)
    resized = page.evaluate_script(%(Math.round(document.querySelector("[data-app-layout-target='leftSidebar']").getBoundingClientRect().width)))
    assert_equal 364 + 3 * 16, resized, "the divider is on the column's left edge, so the left arrow widens it"
    assert_equal "#{resized}px", page.evaluate_script(%(getComputedStyle(document.documentElement).getPropertyValue("--left-sidebar-width").trim())),
      "a page swapped in by a visit reads the width from <html> until the resize controller connects"
    assert_equal "width, visibility", page.evaluate_script(%(getComputedStyle(document.querySelector("[data-app-layout-target='leftSidebar']")).transitionProperty)),
      "only opening and closing animate; a width set by a resize or a visit applies at once"
    find("#sidebar-scroll details", match: :first).find("summary").click

    # Every frame from the click until 600 ms after the destination rendered,
    # however long the visit takes; <html> (which a visit keeps) is marked
    # when sampling is done, so the test waits for that rather than sleeping.
    page.execute_script(<<~JS)
      window.sidebarWidths = []
      let renderedAt = null
      document.addEventListener("turbo:render", () => { renderedAt = performance.now() }, { once: true })
      const sample = (now) => {
        const width = Math.round(document.querySelector("[data-app-layout-target='leftSidebar']").getBoundingClientRect().width)
        window.sidebarWidths.push({ width: width, afterRender: renderedAt !== null })
        if (renderedAt === null || now - renderedAt < 600) requestAnimationFrame(sample)
        else document.documentElement.dataset.sidebarSampled = "true"
      }
      requestAnimationFrame(sample)
    JS
    find("#sidebar-scroll details[open] a[href^='/accounts/']", match: :first).click
    assert_selector "#sidebar-scroll a[data-active-account]"
    assert_selector "html[data-sidebar-sampled]", visible: :all, wait: 10

    samples = page.evaluate_script("window.sidebarWidths")
    assert samples.any? { |sample| sample["afterRender"] }, "no frame of the destination page was sampled"
    assert_equal [ resized ], samples.map { |sample| sample["width"] }.uniq, "the sidebar changed width across the visit"
  ensure
    page.execute_script(%(localStorage.removeItem("sure.sidebarWidth.left"); localStorage.removeItem("sure.sidebarWidth.right")))
  end

  private
    # The widths the inline head script sets before the first paint. Reading
    # them off <html> afterwards would see what sidebar_resize_controller
    # wrote there once it connected, so the page's own script is run again
    # against a stand-in document: same viewport, same stored widths.
    def before_paint_widths
      page.evaluate_script(<<~JS)
        (() => {
          const script = Array.from(document.head.querySelectorAll("script")).find((s) => s.textContent.includes("sure.sidebarWidth."))
          const set = {}
          new Function("document", script.textContent)({ documentElement: { style: { setProperty: (name, value) => { set[name] = value } } } })
          return ["left", "right"].map((side) => set["--" + side + "-sidebar-width"])
        })()
      JS
    end

    # What sidebar_resize_controller applied once it connected; it writes both
    # widths on connect, so wait for them rather than reading too early.
    def kept_widths
      assert_selector "[data-controller~='sidebar-resize'][style*='--left-sidebar-width'][style*='--right-sidebar-width']", visible: :all
      page.evaluate_script(%(["left", "right"].map((side) => document.querySelector("[data-controller~='sidebar-resize']").style.getPropertyValue("--" + side + "-sidebar-width"))))
    end
end
