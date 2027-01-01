import type { TransitionBeforeSwapEvent } from "astro:transitions/client";
import { finishThemeTransition } from "./theme";
import { setActiveById } from "./reading";

const root = document.documentElement;
const reducedMotion = () => matchMedia("(prefers-reduced-motion: reduce)").matches;

function openFoldedAncestors(target: Element) {
  for (let el: Element | null = target; el; el = el.parentElement) {
    if (el instanceof HTMLDetailsElement) el.open = true;
  }
}

// Toggles between jumping to article bottom (when near top) and back to top.
export function toggleScrollEdge() {
  const toBottom = scrollY <= 120;
  scrollTo({ top: toBottom ? document.documentElement.scrollHeight : 0, behavior: reducedMotion() ? "instant" : "smooth" });
}

// Same-page hash links are left to <ClientRouter /> and native fragment navigation, which
// already reveal closed <details> ancestors and honor CSS scroll-behavior / scroll-padding.
// Only the small extras browsers don't do are handled here.
export function initNavigation() {
  document.addEventListener("astro:before-preparation", () => finishThemeTransition());

  // Collapse the inline mobile TOC after choosing a heading from it.
  document.addEventListener("click", (event) => {
    if (!(event.target instanceof Element)) return;
    event.target.closest("details.toc-inline a[href^='#']")?.closest("details")?.removeAttribute("open");
  });

  // Sync TOC highlight (and keep folded branches open on history traversal).
  window.addEventListener("hashchange", () => {
    let id = "";
    try { id = decodeURIComponent(location.hash.slice(1)); } catch {}
    const target = id ? document.getElementById(id) : null;
    if (target) openFoldedAncestors(target);
    setActiveById(id || undefined);
  });

  // Carry active theme into incoming document so native swap never flashes the wrong theme.
  document.addEventListener("astro:before-swap", (event) => {
    const transition = event as TransitionBeforeSwapEvent;
    transition.newDocument.documentElement.dataset.theme = root.dataset.theme;
  });
}
