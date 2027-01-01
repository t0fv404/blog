import { refreshMermaid } from "./article";
import { blog } from "../../../site.config";

const root = document.documentElement;
const reducedMotion = () => matchMedia("(prefers-reduced-motion: reduce)").matches;
let themeTransition: ViewTransition | undefined;

export function syncThemeButton() {
  const dark = root.dataset.theme === "dark";
  const button = document.querySelector<HTMLButtonElement>(".theme-button");
  button?.setAttribute("aria-label", dark ? "切换到浅色模式" : "切换到深色模式");
  button?.setAttribute("aria-pressed", String(dark));
}

export function finishThemeTransition() {
  if (!themeTransition) return;
  themeTransition.skipTransition();
  void themeTransition.finished.catch(() => {});
}

export function onClick(event: MouseEvent): boolean {
  if (!(event.target instanceof Element) || !event.target.closest(".theme-button")) return false;
  if (root.hasAttribute("data-astro-transition") || themeTransition) return true;
  const next = root.dataset.theme === "dark" ? "light" : "dark";
  const apply = () => {
    root.dataset.theme = next;
    try { window[blog.theme.storage].setItem(blog.theme.storageKey, next); } catch {}
    syncThemeButton();
  };
  if (reducedMotion() || !document.startViewTransition) {
    apply();
    refreshMermaid();
    return true;
  }

  const button = (event.target as Element).closest(".theme-button")!;
  const rect = button.getBoundingClientRect();
  const x = rect.left + rect.width / 2;
  const y = rect.top + rect.height / 2;
  root.style.setProperty("--theme-origin-x", `${x}px`);
  root.style.setProperty("--theme-origin-y", `${y}px`);
  root.style.setProperty("--theme-radius", `${Math.hypot(Math.max(x, innerWidth - x), Math.max(y, innerHeight - y)) + 2}px`);
  root.dataset.themeTransition = "";

  const cleanup = () => {
    themeTransition = undefined;
    delete root.dataset.themeTransition;
    for (const p of ["--theme-origin-x", "--theme-origin-y", "--theme-radius"]) root.style.removeProperty(p);
  };
  try {
    themeTransition = document.startViewTransition(apply);
    void themeTransition.ready.catch(() => {});
    void themeTransition.finished.then(() => {
      refreshMermaid();
      cleanup();
    }, cleanup);
  } catch {
    cleanup();
    apply();
    refreshMermaid();
  }
  return true;
}
