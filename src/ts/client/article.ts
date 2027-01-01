// Runtime-only article behaviors that cannot be static HTML: code line hover position,
// footnote hover popups, and Mermaid lazy SVG rendering with theme refresh.

const root = document.documentElement;

// --- Code line hover highlight (single delegated pointer handler) ---
let activeLine: Element | undefined;
let activeScroll: HTMLElement | undefined;

function clearLineHover() {
  activeLine?.classList.remove("is-active");
  activeLine = undefined;
  activeScroll?.style.removeProperty("--code-hover-line-top");
  activeScroll = undefined;
}

export function onPointerMove(event: PointerEvent) {
  if (event.pointerType === "touch" || !(event.target instanceof Element)) return;
  const scroll = event.target.closest<HTMLElement>(".code-scroll");
  if (!scroll) { if (activeScroll) clearLineHover(); return; }
  const gutter = scroll.querySelector(".line-numbers");
  const first = gutter?.firstElementChild;
  if (!first) return;
  const { top, height } = first.getBoundingClientRect();
  const line = gutter.children[Math.floor((event.clientY - top) / height)];
  if (activeScroll && activeScroll !== scroll) clearLineHover();
  activeLine?.classList.remove("is-active");
  activeScroll = scroll;
  activeLine = line;
  if (line) {
    line.classList.add("is-active");
    scroll.style.setProperty("--code-hover-line-top", `${line.getBoundingClientRect().top - scroll.getBoundingClientRect().top}px`);
  } else scroll.style.removeProperty("--code-hover-line-top");
}

export function onPointerOut(event: PointerEvent) {
  const target = event.target instanceof Element ? event.target : null;
  if (target?.closest(".code-scroll") && !(event.relatedTarget instanceof Node && target.closest(".code-scroll")?.contains(event.relatedTarget))) {
    clearLineHover();
  }
}

// --- Footnote hover preview ---
let activeRef: HTMLAnchorElement | undefined;
let hideTimer: number | undefined;
const cancelHide = () => window.clearTimeout(hideTimer);
const scheduleHide = () => {
  cancelHide();
  hideTimer = window.setTimeout(() => {
    const preview = document.querySelector<HTMLElement>(".footnote-preview");
    if (!activeRef?.isConnected || (!activeRef.matches(":hover, :focus-visible") && !preview?.matches(":hover, :focus-within"))) closePreview();
  }, 140);
};
export function closePreview() {
  cancelHide();
  activeRef = undefined;
  const preview = document.querySelector<HTMLElement>(".footnote-preview");
  if (preview) {
    preview.inert = true;
    preview.classList.remove("is-open");
  }
}

export function positionPreview() {
  const preview = document.querySelector<HTMLElement>(".footnote-preview");
  if (!preview || !preview.classList.contains("is-open") || !activeRef) return;
  if (!activeRef.isConnected || !preview.isConnected) { closePreview(); return; }
  const ref = activeRef.getBoundingClientRect();
  if (ref.bottom <= 0 || ref.top >= innerHeight) { closePreview(); return; }
  const width = preview.offsetWidth, height = preview.offsetHeight, edge = 12, gap = 7;
  const above = ref.bottom + gap + height > innerHeight - edge && ref.top - gap >= height + edge;
  preview.style.left = `${Math.max(edge, Math.min(ref.left, innerWidth - width - edge))}px`;
  preview.style.top = `${Math.max(edge, Math.min(above ? ref.top - gap - height : ref.bottom + gap, innerHeight - height - edge))}px`;
  preview.style.setProperty("--footnote-shift", above ? "0.3rem" : "-0.3rem");
}

function showPreview(ref: HTMLAnchorElement) {
  cancelHide();
  if (activeRef === ref && document.querySelector(".footnote-preview.is-open")) return;
  const article = ref.closest(".article-body") ?? document;
  const id = ref.hash.slice(1);
  const note = id && article.querySelector<HTMLElement>(`#${CSS.escape(id)} > .footnote-body`);
  const preview = document.querySelector<HTMLElement>(".footnote-preview");
  if (!note || !preview) return;
  activeRef = ref;
  const content = note.cloneNode(true) as HTMLElement;
  content.querySelectorAll("[id]").forEach(node => node.removeAttribute("id"));
  // Skip copy-only chrome in cloned previews (CSS also hides table copy buttons here).
  preview.replaceChildren(content);
  positionPreview();
  preview.inert = false;
  preview.classList.add("is-open");
}

function refFromEvent(event: Event): HTMLAnchorElement | null {
  if (!(event.target instanceof Element)) return null;
  const ref = event.target.closest<HTMLAnchorElement>(".footnote-ref-link");
  if (!ref) return null;
  if (event instanceof PointerEvent && event.pointerType === "touch") return null;
  return ref;
}

export function onPointerOver(event: PointerEvent) {
  if (event.target instanceof Element && event.target.closest(".footnote-preview")) { cancelHide(); return; }
  const ref = refFromEvent(event);
  if (ref) showPreview(ref);
}
export function onPointerOutFootnote(event: PointerEvent) {
  if (!(event.target instanceof Element)) return;
  const inRef = event.target.closest(".footnote-ref-link");
  const inPreview = event.target.closest(".footnote-preview");
  if (!inRef && !inPreview) return;
  if (event.relatedTarget instanceof Node && (inRef ? inRef : inPreview)?.contains(event.relatedTarget)) return;
  scheduleHide();
}
export function onFocusIn(event: FocusEvent) {
  const ref = refFromEvent(event);
  if (ref && ref.matches(":focus-visible")) showPreview(ref);
}
export function onKeyDownEscape(event: KeyboardEvent) {
  if (event.key === "Escape" && activeRef) closePreview();
}
export function resetArticlePage() {
  clearLineHover();
  closePreview();
  diagramObserver?.disconnect();
  const diagrams = document.querySelectorAll<HTMLElement>(".mermaid-diagram[data-mermaid-source]");
  if (!diagrams.length) return;
  if (!("IntersectionObserver" in window)) {
    for (const d of diagrams) void renderMermaid(d);
    return;
  }
  diagramObserver ??= new IntersectionObserver(entries => {
    for (const { target, isIntersecting } of entries) {
      if (isIntersecting && target instanceof HTMLElement) void renderMermaid(target);
    }
  }, { rootMargin: "160px" });
  diagrams.forEach(d => diagramObserver?.observe(d));
}

// --- Mermaid lazy rendering: per-element theme state, no side Sets/WeakMaps ---
let mermaidPromise: Promise<typeof import("mermaid").default> | undefined;
let mermaidId = 0;
let diagramObserver: IntersectionObserver | undefined;

function loadMermaid() {
  return mermaidPromise ??= import("mermaid").then(({ default: mermaid }) => mermaid, error => {
    mermaidPromise = undefined;
    throw error;
  });
}

async function renderMermaid(container: HTMLElement) {
  const theme = root.dataset.theme === "dark" ? "dark" : "default";
  if (container.dataset.mermaidTheme === theme) return;
  container.dataset.mermaidTheme = theme;
  const current = () => container.isConnected && container.dataset.mermaidTheme === theme;
  const staging = document.createElement("div");
  staging.className = "mermaid-measure";
  staging.setAttribute("aria-hidden", "true");
  try {
    const mermaid = await loadMermaid();
    if (!current()) return;
    mermaid.initialize({ startOnLoad: false, securityLevel: "strict", suppressErrorRendering: true, theme });
    container.append(staging);
    const result = await mermaid.render(`mermaid-diagram-${++mermaidId}`, container.dataset.mermaidSource ?? "", staging);
    if (!current()) return;
    container.innerHTML = result.svg;
    result.bindFunctions?.(container);
    container.classList.remove("is-error");
    container.removeAttribute("role");
  } catch (error) {
    if (!current()) return;
    container.classList.add("is-error");
    container.setAttribute("role", "status");
    container.textContent = `Mermaid 渲染失败：${error instanceof Error ? error.message : String(error)}`;
  } finally {
    staging.remove();
  }
}

export function refreshMermaid() {
  for (const diagram of document.querySelectorAll<HTMLElement>(".mermaid-diagram[data-mermaid-theme]")) {
    void renderMermaid(diagram);
  }
}
