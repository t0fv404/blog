// Unified clipboard actions + pure table formatters. State is exposed only via
// the `data-copy-state` attribute consumed by CSS; a single static live region announces.

type TableFormat = "tsv" | "markdown" | "html";
const timers = new WeakMap<HTMLElement, number>();

// Uses the async Clipboard API when allowed and falls back to execCommand on HTTP origins.
async function writeText(value: string) {
  if (navigator.clipboard?.writeText) {
    try { await navigator.clipboard.writeText(value); return; } catch {}
  }
  const area = document.createElement("textarea");
  area.value = value;
  area.readOnly = true;
  area.style.cssText = "position:fixed;inset-inline-start:-9999px;top:0;opacity:0";
  document.body.append(area);
  area.select();
  area.setSelectionRange(0, value.length);
  try {
    // Legacy fallback for non-secure HTTP origins (Reflect avoids TS 6 deprecation hint on execCommand).
    const exec = Reflect.get(document, "execCommand") as (command: string) => boolean;
    if (!exec.call(document, "copy")) throw new Error("Copy command rejected");
  } finally {
    area.remove();
  }
}

function announce(message: string) {
  const el = document.querySelector<HTMLElement>(".copy-announcer");
  if (!el) return;
  el.textContent = "";
  el.textContent = message;
}

async function runCopy(control: HTMLElement, feedback: HTMLElement, name: string, task: () => Promise<void>) {
  const previous = timers.get(control);
  if (previous !== undefined) window.clearTimeout(previous);
  try {
    await task();
    feedback.dataset.copyState = "copied";
    announce(`${name}：已复制`);
  } catch {
    feedback.dataset.copyState = "error";
    announce(`${name}：无法复制`);
  }
  const isRss = control.dataset.copy === "rss";
  if (isRss) control.setAttribute("aria-label", feedback.dataset.copyState === "copied" ? "RSS 地址已复制" : "无法复制 RSS 地址");
  timers.set(control, window.setTimeout(() => {
    feedback.dataset.copyState = "idle";
    if (isRss) control.setAttribute("aria-label", "复制 RSS 地址");
  }, isRss ? 1600 : 1400));
}

const cellValue = (cell: HTMLTableCellElement) =>
  cell.innerText.replace(/\u00a0/g, " ").replace(/\n{2,}/g, "\n").trim();

export function tableValues(table: HTMLTableElement) {
  // Fast path for ordinary tables without merged cells.
  if (!table.querySelector("[colspan],[rowspan]")) {
    return [...table.rows].map(row => [...row.cells].map(cellValue));
  }
  const rows = [...table.rows];
  const grid: string[][] = rows.map(() => []);
  for (const [y, row] of rows.entries()) {
    const section = row.parentElement;
    const rowsLeft = section instanceof HTMLTableSectionElement ? section.rows.length - row.sectionRowIndex : rows.length - y;
    let x = 0;
    for (const cell of row.cells) {
      while (grid[y][x] !== undefined) x++;
      const height = Math.min(cell.rowSpan || rowsLeft, rowsLeft);
      for (let r = y; r < y + height; r++) for (let c = x; c < x + cell.colSpan; c++) grid[r][c] = "";
      grid[y][x] = cellValue(cell);
      x += cell.colSpan;
    }
  }
  const width = grid.reduce((max, row) => Math.max(max, row.length), 0);
  return grid.map(row => Array.from({ length: width }, (_, x) => row[x] ?? ""));
}

export function tableToTsv(values: string[][]) {
  return values.map(row => row.map(cell => cell.replace(/[\t\r\n]+/g, " ")).join("\t")).join("\n");
}

export function tableToMarkdown(values: string[][], table: HTMLTableElement) {
  if (!values[0]?.length) return "";
  const esc = (cell: string) => cell
    .replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;")
    .replace(/[\\|`*_[\]~]/g, "\\$&").replace(/\r\n?|\n/g, "<br>");
  const line = (row: string[]) => `| ${row.map(esc).join(" | ")} |`;
  const hasHeader = Boolean(table.tHead?.rows.length) || [...table.rows[0].cells].every(cell => cell.tagName === "TH");
  const header = hasHeader ? values[0] : values[0].map(() => "");
  return [header, header.map(() => "---"), ...(hasHeader ? values.slice(1) : values)].map(line).join("\n");
}

function tableToHtml(table: HTMLTableElement) {
  const copy = table.cloneNode(true) as HTMLTableElement;
  copy.querySelectorAll("summary, button, [data-copy-ignore]").forEach(el => el.remove());
  copy.querySelectorAll<HTMLAnchorElement>("a[href]").forEach(link => { link.href = link.href; });
  copy.querySelectorAll<HTMLImageElement>("img[src]").forEach(image => { image.src = image.src; });
  return copy.outerHTML;
}

async function copyTable(table: HTMLTableElement, format: TableFormat) {
  const values = tableValues(table);
  if (format === "markdown") return writeText(tableToMarkdown(values, table));
  if (format === "tsv") return writeText(tableToTsv(values));
  if (navigator.clipboard?.write && typeof ClipboardItem !== "undefined") {
    try {
      await navigator.clipboard.write([new ClipboardItem({
        "text/html": new Blob([tableToHtml(table)], { type: "text/html" }),
        "text/plain": new Blob([tableToTsv(values)], { type: "text/plain" }),
      })]);
      return;
    } catch {}
  }
  await writeText(tableToTsv(values)); // Rich clipboard unavailable (e.g. plain HTTP): degrade to TSV text.
}

// Rasterize rendered Mermaid SVG at 2x with theme background and copy PNG (or download as fallback).
async function copyMermaidImage(svg: SVGSVGElement | null) {
  if (!svg) throw new Error("Mermaid diagram not rendered yet");
  const vb = svg.viewBox?.baseVal;
  const rect = svg.getBoundingClientRect();
  const w = Math.ceil(vb && vb.width > 0 ? vb.width : rect.width);
  const h = Math.ceil(vb && vb.height > 0 ? vb.height : rect.height);
  if (!w || !h) throw new Error("Empty diagram size");

  const clone = svg.cloneNode(true) as SVGSVGElement;
  clone.setAttribute("xmlns", "http://www.w3.org/2000/svg");
  clone.setAttribute("width", String(w));
  clone.setAttribute("height", String(h));
  clone.style.maxWidth = "none";
  const svgText = '<?xml version="1.0" encoding="UTF-8"?>\n' + new XMLSerializer().serializeToString(clone);
  const url = URL.createObjectURL(new Blob([svgText], { type: "image/svg+xml;charset=utf-8" }));
  try {
    const img = await new Promise<HTMLImageElement>((resolve, reject) => {
      const el = new Image();
      el.onload = () => resolve(el);
      el.onerror = () => reject(new Error("Failed to load diagram SVG"));
      el.src = url;
    });
    const scale = 2;
    const canvas = document.createElement("canvas");
    canvas.width = w * scale;
    canvas.height = h * scale;
    const ctx = canvas.getContext("2d");
    if (!ctx) throw new Error("Canvas unavailable");
    ctx.fillStyle = getComputedStyle(document.documentElement).getPropertyValue("--theme-bg").trim() || "#ffffff";
    ctx.fillRect(0, 0, canvas.width, canvas.height);
    ctx.drawImage(img, 0, 0, canvas.width, canvas.height);
    const png = await new Promise<Blob>((resolve, reject) => canvas.toBlob(b => b ? resolve(b) : reject(new Error("PNG encode failed")), "image/png"));

    if (navigator.clipboard?.write && typeof ClipboardItem !== "undefined") {
      try {
        await navigator.clipboard.write([new ClipboardItem({ "image/png": png })]);
        return true;
      } catch {}
    }
    // Non-secure HTTP / clipboard image permission unavailable: download PNG instead.
    const a = document.createElement("a");
    const dl = URL.createObjectURL(png);
    a.href = dl;
    a.download = "mermaid-diagram.png";
    document.body.append(a);
    a.click();
    a.remove();
    window.setTimeout(() => URL.revokeObjectURL(dl), 10_000);
    return false;
  } finally {
    URL.revokeObjectURL(url);
  }
}

// Returns true when the click belonged to a copy control.
export function onClick(event: MouseEvent): boolean {
  if (event.button !== 0 || event.ctrlKey || event.metaKey) return false;
  const target = event.target instanceof Element ? event.target : null;
  const tableBtn = target?.closest<HTMLElement>("[data-copy-table]");
  if (tableBtn) {
    const id = tableBtn.closest<HTMLElement>("[data-table-for]")?.dataset.tableFor;
    const table = id !== undefined ? document.querySelector<HTMLTableElement>(`table[data-table-id="${CSS.escape(id)}"]`) : null;
    if (!table) return true;
    const format = (tableBtn.dataset.copyTable || "tsv") as TableFormat;
    void runCopy(tableBtn, tableBtn, `Copy ${format.toUpperCase()}`, () => copyTable(table, format));
    return true;
  }
  const mathControl = target?.closest<HTMLElement>('[data-copy="math"]');
  if (mathControl) {
    const math = mathControl.querySelector("math");
    const feedback = mathControl.querySelector<HTMLElement>("[data-copy-state]") ?? mathControl;
    if (math) void runCopy(mathControl, feedback, "复制 MathML", () => writeText(new XMLSerializer().serializeToString(math)));
    return true;
  }
  const button = target?.closest<HTMLElement>("[data-copy]");
  if (!button) return false;
  if (button.dataset.copy === "mermaid-image") {
    const svg = button.closest<HTMLElement>("[data-mermaid-view]")?.querySelector<SVGSVGElement>(".mermaid-diagram svg") ?? null;
    const feedbackLabel = button.querySelector<HTMLElement>('[data-copy-label="copied"]');
    void runCopy(button, button, "Mermaid 图片", async () => {
      const copiedToClipboard = await copyMermaidImage(svg);
      if (!copiedToClipboard && feedbackLabel) {
        feedbackLabel.textContent = "Saved!";
        window.setTimeout(() => { feedbackLabel.textContent = "Copied!"; }, 1350);
      }
    });
    return true;
  }
  if (button.dataset.copy === "code") {
    const text = button.closest("[data-code-scope]")?.querySelector("pre")?.textContent ?? "";
    void runCopy(button, button, "复制代码", () => writeText(text));
    return true;
  }
  if (button.dataset.copy === "rss") {
    void runCopy(button, button, "复制 RSS 地址", () => writeText(new URL(button.dataset.copyValue || "/rss.xml", location.origin).href));
    return true;
  }
  return false;
}

export function onKeyDown(event: KeyboardEvent) {
  if (event.key !== "Enter" && event.key !== " ") return;
  const target = event.target;
  if (!(target instanceof HTMLElement) || target.dataset.copy !== "math") return;
  event.preventDefault();
  const math = target.querySelector("math");
  const feedback = target.querySelector<HTMLElement>("[data-copy-state]") ?? target;
  if (math) void runCopy(target, feedback, "复制 MathML", () => writeText(new XMLSerializer().serializeToString(math)));
}
