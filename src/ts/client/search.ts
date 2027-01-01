interface Hit {
  url: string;
  title?: string;
  description?: string;
  category?: string;
  date?: string;
  content?: string;
  excerpt?: string;
  meta?: { title?: string };
}
interface Pagefind {
  init(): Promise<void>;
  search(query: string): Promise<{ results: { data(): Promise<Hit> }[] }>;
}

const base = new URL(import.meta.env.BASE_URL, location.origin);
let pagefind: Promise<Pagefind> | undefined;
let searchTimer: number | undefined;
let version = 0;

function loadPagefind() {
  const url = new URL("pagefind/pagefind.js", base).href;
  return pagefind ??= (import(/* @vite-ignore */ url) as Promise<Pagefind>).then(async index => {
    await index.init();
    return index;
  }).catch(error => {
    pagefind = undefined;
    throw error;
  });
}

async function findHits(query: string, terms: string[]) {
  if (import.meta.env.DEV) {
    // Always read fresh content in dev so edits to articles show up immediately.
    const index: Hit[] = await fetch(new URL("search-index.json", base), { cache: "no-store" })
      .then(response => response.ok ? response.json() : []).catch(() => []);
    const words = terms.map(term => term.toLowerCase());
    return index.filter(({ title, description, date, category, content }) => {
      const searchable = [title, description, date, category, content].join(" ").toLowerCase();
      return words.every(word => searchable.includes(word));
    }).slice(0, 20);
  }
  const index = await loadPagefind();
  const { results } = await index.search(query);
  return await Promise.all(results.slice(0, 20).map(result => result.data()));
}

const entityDecoder = document.createElement("textarea");
function excerptParts(excerpt: string) {
  // A detached <textarea> parses its innerHTML purely as text (no elements/scripts execute),
  // and .value decodes every valid HTML entity natively.
  return excerpt.split(/<\/?mark\b[^>]*>/gi).map(part => {
    entityDecoder.innerHTML = part;
    return entityDecoder.value;
  });
}

function fallbackExcerpt(hit: Hit, terms: string[]) {
  const content = hit.content?.replace(/\s+/g, " ") ?? "";
  const i = content.toLowerCase().indexOf(terms[0].toLowerCase());
  if (i < 0) return hit.description || [hit.category, hit.date].filter(Boolean).join(" · ");
  const start = Math.max(0, i - 65);
  return `${start ? "…" : ""}${content.slice(start, start + 180)}${content.length > start + 180 ? "…" : ""}`;
}

function highlighted(container: HTMLElement, parts: string[]) {
  parts.forEach((part, index) => {
    if (index % 2) {
      const mark = document.createElement("mark");
      mark.textContent = part;
      container.append(mark);
    } else container.append(part);
  });
}

export function positionResults(results: HTMLElement) {
  const box = results.closest<HTMLElement>(".search-box");
  if (!box) return;
  const boxRect = box.getBoundingClientRect();
  const mobile = getComputedStyle(box).position === "static";
  const navRect = box.closest(".site-nav")?.getBoundingClientRect();
  results.style.right = "auto";
  results.style.left = `${(mobile && navRect ? navRect.left : boxRect.left).toFixed(1)}px`;
  results.style.top = `${(mobile && navRect ? boxRect.bottom : boxRect.bottom).toFixed(1)}px`;
  results.style.width = `${(mobile && navRect ? navRect.width : (box.querySelector(".search-field")?.getBoundingClientRect().width ?? boxRect.width)).toFixed(1)}px`;
}

function showStatus(results: HTMLElement, form: HTMLFormElement, message: string) {
  const status = document.createElement("span");
  status.className = "search-empty";
  status.setAttribute("role", "status");
  status.textContent = message;
  results.replaceChildren(status);
  openResults(results, form);
}

function openResults(results: HTMLElement, form: HTMLFormElement) {
  positionResults(results);
  if (!results.matches(":popover-open")) results.showPopover();
  form.querySelector<HTMLInputElement>(".search-input")?.focus({ preventScroll: true });
}

export function closeSearch() {
  window.clearTimeout(searchTimer);
  version++;
  const results = document.querySelector<HTMLElement>("#search-results");
  if (results?.matches(":popover-open")) results.hidePopover();
}

export function onSearchInput(form: HTMLFormElement) {
  window.clearTimeout(searchTimer);
  searchTimer = window.setTimeout(() => void runSearch(form), 120);
}

export function onSearchCompositionEnd(form: HTMLFormElement) {
  window.clearTimeout(searchTimer);
  void runSearch(form);
}

export function onSearchSubmit(event: SubmitEvent) {
  if (!(event.target instanceof HTMLFormElement) || !event.target.classList.contains("search-box")) return;
  event.preventDefault();
  window.clearTimeout(searchTimer);
  void runSearch(event.target);
}

export function onSearchFocusIn(event: FocusEvent) {
  if (event.target instanceof Element && event.target.closest(".search-box") && !import.meta.env.DEV) {
    void loadPagefind().catch(() => {});
  }
}

export function onToggle(event: ToggleEvent) {
  if (!(event.target instanceof HTMLElement) || event.target.id !== "search-results") return;
  const open = event.newState === "open";
  event.target.closest(".search-box")?.querySelector(".search-submit")?.setAttribute("aria-expanded", String(open));
  if (!open) version++;
}

export function repositionOpen() {
  const results = document.querySelector<HTMLElement>("#search-results:popover-open");
  if (results) positionResults(results);
}

async function runSearch(form: HTMLFormElement) {
  const input = form.querySelector<HTMLInputElement>(".search-input");
  const results = form.querySelector<HTMLElement>("#search-results");
  if (!input || !results) return;
  const query = input.value.trim();
  if (!query) { closeSearch(); return; }
  const current = ++version;
  showStatus(results, form, "正在搜索…");
  const terms = query.split(/\s+/).sort((a, b) => b.length - a.length);
  const hits = await findHits(query, terms).catch(error => {
    console.error("无法载入搜索索引", error);
    return null;
  });
  // Never touch a detached DOM from a previous page after navigation.
  if (!results.isConnected || version !== current) return;
  const pattern = new RegExp(`(${terms.map(term => term.replace(/[.*+?^${}()|[\]\\]/g, "\\$&")).join("|")})`, "gi");
  const fragment = document.createDocumentFragment();
  for (const hit of hits ?? []) {
    let url: URL;
    try { url = new URL(hit.url, base); } catch { continue; }
    if (url.origin !== location.origin || !/^https?:$/.test(url.protocol)) continue;
    const link = document.createElement("a");
    link.href = url.href;
    const title = document.createElement("strong");
    highlighted(title, (hit.meta?.title || hit.title || url.pathname).split(pattern));
    const excerpt = document.createElement("small");
    highlighted(excerpt, import.meta.env.DEV ? fallbackExcerpt(hit, terms).split(pattern) : excerptParts(hit.excerpt ?? ""));
    link.append(title, excerpt);
    fragment.append(link);
  }
  if (!fragment.hasChildNodes()) {
    showStatus(results, form, hits ? "没有找到相关文章" : "搜索暂不可用");
    return;
  }
  results.replaceChildren(fragment);
  openResults(results, form);
}

export function initSearch() {
  const form = document.querySelector<HTMLFormElement>(".search-box");
  const input = form?.querySelector<HTMLInputElement>(".search-input");
  if (form && input?.value.trim()) void runSearch(form);
}
