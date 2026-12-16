import { Controller } from "@hotwired/stimulus";

// Drops the sign-in page's coin stacks into place once: month by month, each
// stack from its bottom coin up. Visitors who prefer reduced motion see the
// stacks already in place.
export default class extends Controller {
  connect() {
    if (window.matchMedia("(prefers-reduced-motion: reduce)").matches) return;

    Array.from(this.element.children).forEach((stack, month) => {
      Array.from(stack.children)
        .reverse()
        .forEach((coin, position) => {
          coin.animate(
            [
              { transform: "translateY(-4em)", opacity: 0 },
              { transform: "none", opacity: 1 },
            ],
            {
              duration: 450,
              delay: month * 50 + position * 30,
              easing: "cubic-bezier(.3, 1.5, .5, 1)",
              fill: "backwards",
            },
          );
        });
    });
  }
}
