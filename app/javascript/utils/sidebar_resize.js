// Pure geometry helpers for the resizable app sidebars.
//
// Kept free of any DOM access so the clamping logic can be unit-tested in
// isolation. Must be kept in sync with
// test/javascript/utils/sidebar_resize_test.mjs, and with the inline script in
// app/views/layouts/shared/_head.html.erb, which repeats these bounds to apply
// the stored widths before the first paint.

// Room the main menu takes at the left, its 1rem margin included: the icon
// rail, the labelled menu from NAVBAR_LABELLED_FROM up, nothing when hidden.
export const SIDEBAR_NAVBAR_WIDTH = 100;
export const SIDEBAR_NAVBAR_LABELLED_WIDTH = 228;
export const NAVBAR_LABELLED_FROM = 1280;

export function navbarWidth(viewportWidth, hidden = false) {
  if (hidden) return 0;
  return viewportWidth >= NAVBAR_LABELLED_FROM
    ? SIDEBAR_NAVBAR_LABELLED_WIDTH
    : SIDEBAR_NAVBAR_WIDTH;
}

// Smallest a sidebar may shrink to while still being usable.
export const SIDEBAR_MIN_WIDTH = 240;
// Minimum breathing room the center content must always keep so the dashboard
// stays legible no matter how wide the sidebars are dragged.
export const SIDEBAR_MIN_MAIN_WIDTH = 400;

export const SIDEBAR_DEFAULTS = { left: 364, right: 400 };
// Hard upper bounds per side, regardless of how much room is available.
export const SIDEBAR_ABS_MAX = { left: 480, right: 560 };

// Clamp a requested sidebar width to a value that respects the per-side bounds
// AND guarantees the center column keeps at least SIDEBAR_MIN_MAIN_WIDTH.
//
// rawWidth   - desired width in px (e.g. derived from the pointer position)
// viewportWidth - window.innerWidth
// otherWidth - width another panel takes from the same row (0 if none does)
export function clampSidebarWidth(
  rawWidth,
  {
    viewportWidth,
    otherWidth = 0,
    navbarWidth = SIDEBAR_NAVBAR_WIDTH,
    min = SIDEBAR_MIN_WIDTH,
    minMain = SIDEBAR_MIN_MAIN_WIDTH,
    absMax = Number.POSITIVE_INFINITY,
  } = {},
) {
  const available = viewportWidth - navbarWidth - otherWidth - minMain;
  // Never let the computed max fall below `min`; if the viewport is genuinely
  // too small we pin to `min` and accept the squeeze rather than going invalid.
  const max = Math.max(min, Math.min(absMax, available));
  const clamped = Math.min(Math.max(rawWidth, min), max);
  return Math.round(clamped);
}
