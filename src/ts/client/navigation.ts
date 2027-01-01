import type { TransitionBeforePreparationEvent, TransitionBeforeSwapEvent } from "astro:transitions/client";
import { finishThemeTransition } from "./theme";
import { releasePin, setActiveById } from "./reading";

const root = document.documentElement;
const reducedMotion = () => matchMedia("(prefers-reduced-motion: reduce)").matches;
const normalizePath = (pathname: string) => pathname.replace(/\/$/, "");

export function animateScrollToTop() {
  scrollTo({ top: 0, behavior: reducedMotion() ? "instant" : "smooth" });
}

// Toggles between jumping to article bottom (when near top) and back to top.
export function toggleScrollEdge() {
  const toBottom = scrollY <= 120;
  releasePin();
  scrollTo({ top: toBottom ? document.documentElement.scrollHeight : 0, behavior: reducedMotion() ? "instant" : "smooth" });
}

export function jumpToAnchor(target: Element | undefined, hash: string) {
  for (let details = target?.closest<HTMLDetailsElement>("details:not([open])"); details;
    details = details.parentElement?.closest<HTMLDetailsElement>("details:not([open])")) {
    details.open = true;
  }
  if (hash && hash !== location.hash) {
    history.pushState(history.state, "", `${location.pathname}${location.search}${hash}`);
  }
  if (!target) { animateScrollToTop(); return; }
  target.scrollIntoView({ behavior: reducedMotion() ? "instant" : "smooth", block: "start" });
  if (target instanceof HTMLElement) {
    if (target.tabIndex < 0 && !target.hasAttribute("tabindex")) {
      target.tabIndex = -1;
      target.addEventListener("blur", () => target.removeAttribute("tabindex"), { once: true });
    }
    target.focus({ preventScroll: true });
  }
}

// Capture-phase click: handles in-article, preview and TOC hash links before ClientRouter.
export function onAnchorClickCapture(event: MouseEvent) {
  if (event.defaultPrevented || event.button !== 0 || event.ctrlKey || event.metaKey || event.shiftKey || event.altKey) return;
  const link = event.target instanceof Element && event.target.closest<HTMLAnchorElement>("a[href]");
  if (!link || !link.closest(".article-body, [data-footnote-preview], .heading-tree") ||
      link.hasAttribute("download") || link.hasAttribute("data-astro-reload") ||
      (link.target && link.target.toLowerCase() !== "_self")) return;
  let url: URL;
  try { url = new URL(link.href); } catch { return; }
  if (url.origin !== location.origin || normalizePath(url.pathname) !== normalizePath(location.pathname) || url.search !== location.search) return;
  let target: Element | undefined;
  let anchorId = "";
  if (url.hash) {
    try { anchorId = decodeURIComponent(url.hash.slice(1)); } catch { return; }
    target = document.getElementById(anchorId) ?? document.getElementsByName(anchorId)[0];
    if (!target && anchorId.toLowerCase() !== "top") return;
  }
  event.preventDefault();
  event.stopPropagation();
  jumpToAnchor(target, url.hash);
  if (anchorId && target) setActiveById(anchorId);
  link.closest<HTMLDetailsElement>("details.toc-inline")?.removeAttribute("open");
}

function cardTitleFor(doc: Document, target: URL) {
  for (const link of doc.querySelectorAll<HTMLAnchorElement>(".post-entry[href]")) {
    if (normalizePath(new URL(link.getAttribute("href") ?? "", target).pathname) === normalizePath(target.pathname)) {
      return link.querySelector("[data-card-title]");
    }
  }
  return null;
}

function visibleHeader() {
  const header = document.querySelector(".site-header");
  const bounds = header?.getBoundingClientRect();
  return bounds && bounds.bottom > 0 && bounds.top < innerHeight ? header : null;
}

// Pairs elements for ClientRouter view transitions without overriding its loader.
export function initNavigation() {
  let prep: TransitionBeforePreparationEvent | undefined;
  let navId = 0;
  let activeBatch: { id: string; items: [Element, string][] } | undefined;
  const cleanBatch = (b: { id: string; items: [Element, string][] }) => {
    for (const [el, attr] of b.items) if (el.getAttribute(attr) === b.id) el.removeAttribute(attr);
  };

  document.addEventListener("astro:before-preparation", (event) => {
    if (activeBatch) cleanBatch(activeBatch);
    activeBatch = undefined;
    finishThemeTransition();
    prep = event as TransitionBeforePreparationEvent;
  });

  document.addEventListener("astro:after-preparation", () => {
    const t = prep;
    prep = undefined;
    if (!t || t.defaultPrevented || t.signal.aborted || reducedMotion() || normalizePath(t.from.pathname) === normalizePath(t.to.pathname)) return;
    const native = Boolean(document.startViewTransition);
    const incoming = t.newDocument;
    const traversing = t.navigationType === "traverse";
    const clickedCard = t.sourceElement?.closest(".post-entry")?.querySelector("[data-card-title]");
    const sourceCard = clickedCard ?? (traversing ? cardTitleFor(document, t.to) : undefined);
    const targetCard = traversing ? cardTitleFor(incoming, t.from) : undefined;
    const oldTitle = sourceCard ?? (targetCard ? document.querySelector(".article-title") : null);
    const newTitle = sourceCard ? incoming.querySelector(".article-title") : targetCard;

    const b = { id: String(++navId), items: [] as [Element, string][] };
    const mark = (el: Element | null | undefined, attr: string) => { if (el) { el.setAttribute(attr, b.id); b.items.push([el, attr]); } };
    const header = visibleHeader();
    if (native) mark(header, "data-header-flight");
    if (native && oldTitle && newTitle) { mark(oldTitle, "data-title-flight"); mark(newTitle, "data-title-flight"); }
    if (sourceCard && newTitle) mark(incoming.querySelector(".site-main"), "data-article-enter");
    activeBatch = b;

    const onAfterSwap = () => {
      if (activeBatch === b && (native || !header)) mark(document.querySelector(".site-header"), "data-header-flight");
    };
    t.signal.addEventListener("abort", () => {
      cleanBatch(b);
      document.removeEventListener("astro:after-swap", onAfterSwap);
      if (activeBatch === b) activeBatch = undefined;
    }, { once: true });
    document.addEventListener("astro:after-swap", onAfterSwap, { once: true });
  });

  // Browser Back/Forward between pushed anchor entries: open folded ancestors and jump to the fragment.
  window.addEventListener("hashchange", () => {
    if (!location.hash) { setActiveById(undefined); animateScrollToTop(); return; }
    let id: string;
    try { id = decodeURIComponent(location.hash.slice(1)); } catch { return; }
    const target = document.getElementById(id);
    if (!target) return;
    for (let details = target.closest<HTMLDetailsElement>("details:not([open])"); details;
      details = details.parentElement?.closest<HTMLDetailsElement>("details:not([open])") ?? null) {
      details.open = true;
    }
    // Browser natively scrolls to the fragment on history traversal; keep highlight in sync.
    setActiveById(id);
  });

  // The single astro:before-swap hook in the project.
  document.addEventListener("astro:before-swap", (event) => {
    const transition = event as TransitionBeforeSwapEvent;
    transition.newDocument.documentElement.dataset.theme = root.dataset.theme;
    if (normalizePath(transition.from.pathname) === normalizePath(transition.to.pathname)) {
      void transition.viewTransition?.ready?.catch(() => {});
      transition.viewTransition?.skipTransition?.();
      return;
    }
    const b = activeBatch;
    if (!b) return;
    const vt = transition.viewTransition;
    if (vt && "finished" in vt) void vt.finished.then(() => cleanBatch(b), () => cleanBatch(b));
    window.setTimeout(() => cleanBatch(b), 2000);
  });
}
