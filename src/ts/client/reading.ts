// Table of contents: reading progress rail, active-heading tracking and native
// <details> branch folding. Position-based active lookup (rather than a narrow
// IntersectionObserver band) stays accurate after anchor jumps and fast scrolls.

let activeId: string | undefined;
let pinnedId: string | undefined; // explicit anchor-jump target, released when scrolling away
let headingEls: HTMLElement[] = [];
let linksById = new Map<string, HTMLAnchorElement[]>();
let articleEl: HTMLElement | null = null;
let progressFillEl: HTMLElement | null = null;
let edgeButtons: HTMLElement[] = [];
const autoOpened = new Set<HTMLDetailsElement>();

function markCurrent(id: string) {
  if (id === activeId) return;
  if (activeId) for (const link of linksById.get(activeId) ?? []) link.removeAttribute("aria-current");
  activeId = id;

  const next = new Set<HTMLDetailsElement>();
  const activeLinks = (linksById.get(id) ?? []).filter(link => link.isConnected);
  for (const link of activeLinks) {
    link.setAttribute("aria-current", "location");
    for (let d = link.closest<HTMLDetailsElement>("details.fold"); d; d = d.parentElement?.closest<HTMLDetailsElement>("details.fold") ?? null) {
      if (!d.classList.contains("toc-inline")) next.add(d); // outer inline <details> is user-controlled
    }
  }

  // Close only branches the script opened itself; user-toggled branches are never auto-closed.
  for (const branch of autoOpened) {
    if (!branch.isConnected) { autoOpened.delete(branch); continue; }
    if (!next.has(branch)) { branch.open = false; autoOpened.delete(branch); }
  }
  for (const branch of next) {
    if (!branch.open) { branch.open = true; autoOpened.add(branch); }
  }

  // Reveal active links inside a scrollable sidebar without moving the page itself.
  for (const link of activeLinks) {
    const scroller = link.closest<HTMLElement>("[data-toc]");
    if (!scroller) continue;
    const c = scroller.getBoundingClientRect(), r = link.getBoundingClientRect();
    if (r.top < c.top + 8) scroller.scrollTop += r.top - c.top - 8;
    else if (r.bottom > c.bottom - 8) scroller.scrollTop += r.bottom - c.bottom + 8;
  }
}

export function onClick(event: MouseEvent) {
  const summary = event.target instanceof Element ? event.target.closest("summary") : null;
  const details = summary?.parentElement;
  // A manual toggle transfers branch ownership to the user before <details> flips open.
  if (details instanceof HTMLDetailsElement && details.closest("[data-toc-tree]")) autoOpened.delete(details);
}

export function setActiveById(id?: string) {
  pinnedId = id;
  if (id) markCurrent(id);
}

// Released on explicit user scroll input (wheel/touch/keys), never by programmatic smooth scroll.
export function releasePin() {
  pinnedId = undefined;
}

export function resetPage() {
  autoOpened.clear();
  activeId = undefined;
  pinnedId = undefined;
  linksById = new Map();
  for (const link of document.querySelectorAll<HTMLAnchorElement>("[data-toc-tree] a[href^='#']")) {
    const href = link.getAttribute("href") ?? "";
    let id: string;
    try { id = decodeURIComponent(href.slice(1)); } catch { continue; }
    if (!id) continue;
    const list = linksById.get(id);
    if (list) list.push(link); else linksById.set(id, [link]);
  }
  // Order headings by their position in the article DOM, NOT TOC link order (in the
  // sidebar tree a <details> subtree precedes its parent <a> in DOM order).
  headingEls = [...document.querySelectorAll<HTMLElement>(
    ".article-column h1[id], .article-column h2[id], .article-column h3[id], .article-column h4[id], .article-column h5[id], .article-column h6[id], .article-column [role='heading'][id]",
  )].filter(el => linksById.has(el.id));
  articleEl = document.querySelector<HTMLElement>(".article-column");
  progressFillEl = document.querySelector<HTMLElement>("[data-toc-progress]");
  edgeButtons = [...document.querySelectorAll<HTMLElement>("[data-scroll-edge]")];
}

export function updateProgress() {
  // Batch all layout reads first (called once per rAF frame from index.ts).
  const y = scrollY, vh = innerHeight;
  const article = articleEl?.isConnected ? articleEl : (articleEl = document.querySelector<HTMLElement>(".article-column"));
  const start = article ? article.getBoundingClientRect().top + y : 0;
  const travel = (article ? article.offsetHeight : document.documentElement.scrollHeight) - vh;
  const progress = travel > 0 ? Math.min(1, Math.max(0, (y - start) / travel)) : 0;
  const tops = headingEls.map(el => el.getBoundingClientRect().top);

  const fill = progressFillEl?.isConnected ? progressFillEl : (progressFillEl = document.querySelector<HTMLElement>("[data-toc-progress]"));
  if (fill) fill.style.transform = `scaleY(${progress.toFixed(4)})`;

  // At the top offer "jump to bottom"; once scrolled away offer "back to top".
  const mode = y <= 120 ? "bottom" : "top";
  for (const btn of edgeButtons.filter(b => b.isConnected)) {
    if (btn.dataset.mode !== mode) {
      btn.dataset.mode = mode;
      btn.textContent = mode === "bottom" ? "跳转到底部" : "回到顶部";
    }
  }

  if (!headingEls.length) return;
  // Hold explicit jump target during programmatic scroll; released only on user input.
  if (pinnedId) {
    markCurrent(pinnedId);
    return;
  }

  const line = Math.max(90, vh * 0.18);
  let index = 0;
  for (let i = 0; i < tops.length; i++) if (tops[i] <= line) index = i;
  if (y + vh >= document.documentElement.scrollHeight - 2) index = tops.length - 1;
  markCurrent(headingEls[index].id);
}
