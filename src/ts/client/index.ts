// Single composition root: all DOM and Astro lifecycle listeners are registered here
// exactly once. Feature modules are pure functions with no import-time side effects.
import * as navigation from "./navigation";
import * as theme from "./theme";
import * as copy from "./copy";
import * as reading from "./reading";
import * as search from "./search";
import * as article from "./article";

navigation.initNavigation();

document.addEventListener("click", event => navigation.onAnchorClickCapture(event), { capture: true });
document.addEventListener("click", (event) => {
  reading.onClick(event);
  if (theme.onClick(event) || copy.onClick(event)) return;
  if (!(event.target instanceof Element)) return;
  if (event.target.closest("[data-scroll-edge]")) { navigation.toggleScrollEdge(); return; }
  if (event.target.closest("[data-footnote-preview] a")) article.closePreview();
});
document.addEventListener("keydown", (event) => {
  if (["ArrowDown", "ArrowUp", "PageDown", "PageUp", "Home", "End", " "].includes(event.key)) reading.releasePin();
  copy.onKeyDown(event);
  article.onKeyDownEscape(event);
});
document.addEventListener("pointermove", article.onPointerMove, { passive: true });
document.addEventListener("pointerout", (event) => {
  article.onPointerOut(event);
  article.onPointerOutFootnote(event);
}, { passive: true });
document.addEventListener("pointerover", article.onPointerOver, { passive: true });
document.addEventListener("focusin", (event) => {
  article.onFocusIn(event);
  search.onSearchFocusIn(event);
});
const withSearchForm = (event: Event, fn: (form: HTMLFormElement) => void) => {
  if (event instanceof InputEvent && event.isComposing) return;
  if (!(event.target instanceof Element) || !event.target.matches(".search-input")) return;
  const form = event.target.closest<HTMLFormElement>("form");
  if (form) fn(form);
};
document.addEventListener("input", event => withSearchForm(event, search.onSearchInput));
document.addEventListener("compositionend", event => withSearchForm(event, search.onSearchCompositionEnd));
document.addEventListener("submit", search.onSearchSubmit);
document.addEventListener("toggle", (event) => {
  if (event instanceof ToggleEvent) search.onToggle(event);
}, { capture: true });

// Coalesce high-frequency scroll/resize events into one layout pass per animation frame.
let framePending = false;
const onScrollOrResize = () => {
  if (framePending) return;
  framePending = true;
  requestAnimationFrame(() => {
    framePending = false;
    reading.updateProgress();
    article.positionPreview();
    search.repositionOpen();
  });
};
window.addEventListener("scroll", onScrollOrResize, { passive: true });
window.addEventListener("resize", onScrollOrResize, { passive: true });
window.addEventListener("wheel", () => reading.releasePin(), { passive: true });
window.addEventListener("touchmove", () => reading.releasePin(), { passive: true });

// Official Astro lifecycle: fires once on initial load and after every ClientRouter swap.
const onPage = () => {
  theme.syncThemeButton();
  reading.resetPage();
  article.resetArticlePage();
  reading.updateProgress();
  search.initSearch();
};
document.addEventListener("astro:page-load", onPage);
if (document.readyState === "loading") document.addEventListener("DOMContentLoaded", onPage, { once: true });
else onPage();
