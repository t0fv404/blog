// Table of contents progress ring and active-heading tracking. Uses native popover
// and <details> states; observers are rebound only on Astro's single astro:page-load hook.

let watch: IntersectionObserver | undefined;
let activeLink: HTMLAnchorElement | undefined;
let openBranches: HTMLDetailsElement[] = [];

function markCurrent(link: HTMLAnchorElement) {
  if (!link.isConnected || link === activeLink) return;
  activeLink?.removeAttribute("aria-current");
  activeLink = link;
  activeLink.setAttribute("aria-current", "location");
  const next: HTMLDetailsElement[] = [];
  for (let d = link.closest<HTMLDetailsElement>("details.fold"); d; d = d.parentElement?.closest<HTMLDetailsElement>("details.fold") ?? null) next.push(d);
  for (const branch of openBranches) if (branch.isConnected && !next.includes(branch)) branch.open = false;
  for (const branch of next) branch.open = true;
  openBranches = next;
}

export function resetPage() {
  watch?.disconnect();
  watch = undefined;
  activeLink = undefined;
  openBranches = [];
  const panel = document.querySelector<HTMLElement>(".heading-panel");
  const links = [...(panel?.querySelectorAll<HTMLAnchorElement>('.heading-tree a[href^="#"]') ?? [])];
  const byHash = new Map(links.map(a => [decodeURIComponent(a.hash.slice(1)), a]));
  const headings = [...byHash.keys()].map(id => document.getElementById(id)).filter((el): el is HTMLElement => Boolean(el));
  const initial = headings.findLast(h => h.getBoundingClientRect().top <= innerHeight * 0.3) ?? headings[0];
  if (initial) markCurrent(byHash.get(initial.id)!);
  if (!headings.length || !("IntersectionObserver" in window)) return;
  watch = new IntersectionObserver(entries => {
    for (const entry of entries) {
      if (entry.isIntersecting && entry.target.isConnected) {
        const link = byHash.get(entry.target.id);
        if (link) markCurrent(link);
      }
    }
  }, { rootMargin: "-15% 0px -70% 0px" });
  headings.forEach(h => watch?.observe(h));
}

export function updateProgress() {
  const ring = document.querySelector<SVGCircleElement>(".progress-ring-value");
  if (!ring) return;
  const article = document.querySelector<HTMLElement>(".article-column");
  let progress = 0;
  if (article) {
    const start = article.getBoundingClientRect().top + scrollY;
    const travel = article.offsetHeight - innerHeight;
    progress = travel > 0 ? Math.min(1, Math.max(0, (scrollY - start) / travel)) : 0;
  } else {
    const max = document.documentElement.scrollHeight - innerHeight;
    progress = max > 0 ? Math.min(1, Math.max(0, scrollY / max)) : 0;
  }
  const length = Number(ring.dataset.length ?? (ring.dataset.length = String(ring.getTotalLength())));
  if (ring.style.strokeDasharray !== String(length)) ring.style.strokeDasharray = String(length);
  ring.style.strokeDashoffset = String(length * (1 - progress));
}

// Native popover toggle events do not bubble; index.ts registers this in capture phase.
export function onToggle(event: ToggleEvent) {
  if (!(event.target instanceof HTMLElement)) return;
  if (event.target.classList.contains("heading-panel")) {
    const button = document.querySelector<HTMLButtonElement>(".reading-progress-button");
    const open = event.newState === "open";
    button?.setAttribute("aria-expanded", String(open));
    button?.setAttribute("aria-label", open ? "关闭页面目录" : "打开页面目录");
  }
}

