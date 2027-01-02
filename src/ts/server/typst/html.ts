import type { CheerioAPI } from "cheerio";
import { bundledLanguages, createHighlighter, type BundledLanguage, type LanguageInput } from "shiki";
import type { MarkdownHeading } from "astro";
import { blog } from "../../../../site.config";
import { markAstroImages } from "./images";

type El = ReturnType<CheerioAPI>;
const headingSelector = 'h1, h2, h3, h4, h5, h6, [role="heading"][aria-level]';
const CALLOUT_SELECTOR = 'div[style^="border-inline-start:"]';
const FEEDBACK = '<span class="copy-feedback" data-copy-label="copied" aria-hidden="true">Copied!</span><span class="copy-feedback" data-copy-label="error" aria-hidden="true">Failed</span>';
const LINE_SCROLL = '<div class="code-scroll" data-code-scroll tabindex="0" aria-label="代码内容"></div>';
const escHtml = (s: string) => s.replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;");

function mk($: CheerioAPI, html: string): El {
  return $(html).first();
}

function mkFold($: CheerioAPI, className = "", open = false) {
  const details = mk($, `<details class="fold${className ? ` ${className}` : ""}"${open ? " open" : ""}><summary></summary><div class="fold-body"></div></details>`);
  return { details, summary: details.children("summary"), body: details.children("div") };
}

// Static markup matching the .copy-control CSS contract (never built at runtime).
function copyControl($: CheerioAPI, className: string, ariaLabel: string, label: string, attrs: Record<string, string> = {}, extraPrefix = "") {
  const cls = className ? ` ${className}` : "";
  const btn = mk($, `<button type="button" class="copy-control${cls}" data-copy-state="idle" data-pagefind-ignore><span data-copy-label="idle" aria-hidden="true"></span>${FEEDBACK}</button>`)
    .attr({ "aria-label": ariaLabel, ...attrs });
  const idle = btn.children("span").first();
  if (extraPrefix) idle.append(mk($, '<span class="table-copy-label-extra"></span>').text(extraPrefix));
  idle.append(label);
  return btn;
}

// Build-time Shiki highlighting (server-side singleton). Emits flat token spans WITHOUT
// wrapping <span class="line"> blocks, so \n between blocks never creates extra lines in <pre>.
const SHIKI_LANGS = bundledLanguages as unknown as Record<string, LanguageInput>;
// Map C fences to the C++ grammar so typedef'd types (WORD, Elf32_Word, etc.) get type colors.
const LANG_ALIASES: Record<string, string> = { c: "cpp", "c++": "cpp", "c#": "csharp", shell: "bash", conf: "ini", tab: "bash" };
const PLAIN_LANGS = new Set(["text", "txt", "plain", "plaintext", ""]);

let shikiInstance: ReturnType<typeof createHighlighter> | undefined;
let shikiQueue: Promise<unknown> = Promise.resolve();
const requestedLangs = new Set<string>();

async function highlightCodeHtml(source: string, lang: string) {
  const lower = lang.trim().toLowerCase();
  if (PLAIN_LANGS.has(lower)) return undefined;
  const key = LANG_ALIASES[lower] ?? lower;
  if (key === "plaintext" || !(key in SHIKI_LANGS)) return undefined;

  try {
    shikiInstance ??= createHighlighter({ themes: ["github-light", "github-dark"], langs: [] });
    const hl = await shikiInstance;
    if (!requestedLangs.has(key)) {
      const job = shikiQueue.then(async () => {
        await hl.loadLanguage(SHIKI_LANGS[key]);
        requestedLangs.add(key);
      });
      shikiQueue = job.catch(() => {});
      await job;
    }
    const { tokens } = hl.codeToTokens(source, { lang: key as BundledLanguage, themes: { light: "github-light", dark: "github-dark" } });
    return tokens.map(line => line.map(t => {
      const style = t.htmlStyle as Record<string, string> | undefined;
      const light = style?.color, dark = style?.["--shiki-dark"];
      if (!light && !dark) return escHtml(t.content);
      const vars = `${light ? `--shiki-light: ${light};` : ""}${dark ? ` --shiki-dark: ${dark};` : ""}`.trim();
      return `<span style="${vars}">${escHtml(t.content)}</span>`;
    }).join("")).join("\n");
  } catch {
    shikiInstance = undefined;
    return undefined; // never drop an article because highlighting failed
  }
}

async function formatCodeBlocks($: CheerioAPI) {
  for (const node of $("pre").toArray()) {
    const pre = $(node);
    const code = pre.find("code").first();
    const rawText = (code.length ? code : pre).text();
    const lineCount = rawText.replace(/\r?\n$/, "").split(/\r?\n/).length;
    const lang = code.attr("data-lang") ?? "";
    const isMermaid = lang.toLowerCase() === "mermaid";
    const highlighted = await highlightCodeHtml(rawText, lang);
    if (highlighted !== undefined) code.html(highlighted);

    const details = mk($, `<details class="fold"${isMermaid ? "" : " open"}><summary class="code-head"><span class="code-language"></span></summary><div class="fold-body">${LINE_SCROLL}</div></details>`);
    details.children("summary").attr({ "aria-label": isMermaid ? "Mermaid 源码" : lang ? `${lang} 代码` : "代码内容", "data-pagefind-ignore": "" })
      .children("span").text(isMermaid ? "Mermaid · 源码" : lang);
    const numbers = `<span class="line-numbers" aria-hidden="true" data-line-numbers data-copy-ignore data-pagefind-ignore>${Array.from({ length: lineCount }, (_, i) => `<span class="line-number">${i + 1}</span>`).join("")}</span>`;
    const scroll = details.find(".code-scroll").append(mk($, numbers));

    const frame = mk($, '<div data-code-scope></div>').addClass(isMermaid ? "mermaid-source fold-with-actions" : "code-frame fold-with-actions")
      .append(details, copyControl($, "code-copy fold-actions", "复制代码", "Copy", { "data-copy": "code" }));
    pre.addClass("code-pre");
    if (isMermaid) {
      // Figure fold (default open) with PNG copy; source fold + source copy below stay independent.
      const diagram = mk($, '<div class="mermaid-diagram"></div>').attr("data-mermaid-source", rawText).text("正在渲染 Mermaid 图表…");
      const fig = mkFold($, "mermaid-figure", true);
      fig.summary.addClass("code-head").attr({ "aria-label": "Mermaid 图表（点击折叠或展开）", "data-pagefind-ignore": "" })
        .append(mk($, '<span class="code-language"></span>').text("Mermaid 图表"));
      fig.body.append(diagram);
      const view = mk($, '<div class="mermaid-view fold-with-actions" data-mermaid-view></div>')
        .append(fig.details, copyControl($, "code-copy mermaid-copy fold-actions", "复制 Mermaid 图片（PNG）", "Copy PNG", { "data-copy": "mermaid-image" }));
      pre.replaceWith(mk($, '<div class="code-frame mermaid-frame"></div>').append(view, frame));
    } else pre.replaceWith(frame);
    scroll.append(pre);
  }
}

function formatMath($: CheerioAPI) {
  for (const node of $("math").toArray()) {
    const math = $(node);
    const block = math.attr("display") === "block";
    const control = mk($, block ? "<div></div>" : "<span></span>")
      .addClass(block ? "math-copy math-block" : "math-copy math-inline")
      .attr({ tabindex: "0", "aria-label": "复制 MathML", "data-copy": "math" });
    math.replaceWith(control);
    if (block) {
      const scroll = mk($, '<div class="math-scroll"></div>').append(math);
      control.append(scroll);
    } else control.append(math);
    control.append(mk($, `<span class="math-copy-hint copy-control" aria-hidden="true" data-copy-state="idle" data-copy-ignore data-pagefind-ignore><span data-copy-label="idle">Copy MathML</span>${FEEDBACK}</span>`));
  }
}

// Tag Theorion callout blocks once so CSS and DOM checks never match inline style strings.
function formatCallouts($: CheerioAPI) {
  $(CALLOUT_SELECTOR).addClass("callout");
}

function formatMedia($: CheerioAPI) {
  for (const node of $("table").toArray()) {
    const table = $(node);
    if (!table.parent().hasClass("table-scroll")) table.wrap(mk($, '<div class="table-scroll"></div>'));
  }
  const tables = $("table").toArray();

  const counters = { image: 0, table: 0, figure: 0 };
  const labels = { image: "图片", table: "表格", figure: "图" };
  const figureNumbers = new Map<string, number>();
  for (const node of $("figure, .table-scroll, img").toArray()) {
    const element = $(node);
    if (element.closest(".content-disclosure, .post-entry, .footnote-endnote").length) continue;
    if (element.is(".callout > p:first-child > span > img.typst-frame")) {
      element.attr("alt", "");
      continue;
    }
    const isFigure = element.is("figure");
    const kind: keyof typeof counters = element.hasClass("table-scroll") || (isFigure && element.find("table").length) ? "table"
      : element.is("img") || (isFigure && element.find("img").length) ? "image" : "figure";
    const paragraph = element.is("img") ? element.closest("p") : null;
    const media = paragraph && !paragraph.text().trim() && paragraph.find("img").length === 1 ? paragraph : element;
    const number = ++counters[kind];
    if (isFigure && kind !== "figure" && element.attr("id")) figureNumbers.set(element.attr("id")!, number);

    const { details, summary, body } = mkFold($, "content-disclosure", true);
    summary.append(mk($, '<span class="disclosure-label"></span>').text(`${labels[kind]}${number}：`));
    body.addClass("disclosure-body");
    media.replaceWith(details);
    body.append(media);
  }

  for (const linkNode of $('.figure-ref > a[href^="#"]').toArray()) {
    const link = $(linkNode);
    const number = figureNumbers.get(decodeURIComponent((link.attr("href") ?? "").slice(1)));
    const last = link.contents().toArray().at(-1);
    if (number !== undefined && last?.type === "text") last.data = last.data.replace(/\d+$/, String(number));
  }

  for (const [tableIndex, node] of tables.entries()) {
    const table = $(node);
    table.attr("data-table-id", String(tableIndex));
    const scroll = table.parent();
    if (table.find("tr").length === 0 || !scroll.hasClass("table-scroll")) continue;
    const actions = mk($, '<div class="table-copy-actions" role="group" aria-label="复制表格" data-copy-ignore></div>').attr("data-table-for", String(tableIndex));
    for (const [format, label] of [["tsv", "TSV"], ["markdown", "Markdown"], ["html", "HTML"]] as const) {
      actions.append(copyControl($, "", `Copy ${label}`, label, { "data-copy-table": format }, "Copy "));
    }
    const details = scroll.closest("details.content-disclosure");
    if (details.length && !details.parent().is(".table-disclosure")) {
      const wrapper = mk($, '<div class="table-disclosure fold-with-actions"></div>');
      actions.addClass("fold-actions");
      details.replaceWith(wrapper);
      wrapper.append(details, actions);
    } else scroll.before(actions);
  }
}

// Give each content image its own local horizontal scroll container (caption stays outside).
function wrapImageScrolls($: CheerioAPI) {
  for (const node of $("img").toArray()) {
    const img = $(node);
    if (img.closest(".callout, .table-scroll, .img-scroll, .mermaid-diagram, .footnotes-endnotes").length) continue;
    img.wrap('<span class="img-scroll"></span>');
  }
}

function formatEndnotes($: CheerioAPI) {
  $("section[role='doc-endnotes']").each((_, node) => {
    const section = $(node).addClass("footnotes-endnotes").attr("aria-label", "脚注");
    section.children("ol").removeAttr("style");
    section.prepend(mk($, "<h2></h2>").text(blog.posts.footnotesHeading));
    section.children("ol").children("li").each((_, itemNode) => {
      const item = $(itemNode).addClass("footnote-endnote");
      const backlink = item.find("[role='doc-backlink']").first();
      const link = backlink.children("a").first();
      const number = link.text().trim();
      if (!number) return;
      const paragraph = backlink.parent("p");
      link.remove().text(number.endsWith(".") ? number : `${number}.`).attr("aria-label", `返回脚注 ${number} 的引用处`).addClass("footnote-number");
      backlink.remove();
      if (paragraph.length && !paragraph.text().trim() && !paragraph.children().length) paragraph.remove();
      const body = mk($, "<div class='footnote-body'></div>").append(item.contents());
      item.append(link, body);
    });
  });
  $("[role='doc-noteref'] > a").each((_, node) => {
    const link = $(node);
    link.addClass("footnote-ref-link").attr("aria-label", `跳转到脚注 ${link.text().trim()}`);
    link.parent().addClass("footnote-ref");
  });
}

// Runs once per build. Emits native <details>/<button> HTML so browsers never build chrome.
export async function prepareTypstPage($: CheerioAPI, title: string) {
  const renderedTitle = $("[data-typst-title]").first();
  const richTitle = renderedTitle.html();
  renderedTitle.remove();
  const first = $(headingSelector).first();
  const repeated = first.is("h1") && first.text().trim() === title.trim();
  const titleHtml = richTitle || (repeated && first.children().length ? first.html() : undefined);
  const titleId = repeated ? first.attr("id") : undefined;
  if (repeated) first.remove();

  formatEndnotes($);
  formatCallouts($);
  await formatCodeBlocks($);
  formatMath($);
  formatMedia($);
  wrapImageScrolls($);
  const imagePaths = markAstroImages($);
  $("img[src]:not([loading])").attr("loading", "lazy");
  $("img[src]:not([decoding])").attr("decoding", "async");

  $(".quote-block > .quote-body > .quote-attribution").each((_, node) => {
    const credit = $(node);
    const paragraph = credit.prev("p");
    if (paragraph.length) paragraph.append(" ", credit);
  });

  const usedIds = new Set($("[id]").map((_, element) => $(element).attr("id")!).get());
  let mainId = titleId ?? "heading-0";
  while (usedIds.has(mainId)) mainId += "-";
  usedIds.add(mainId);
  const headings: MarkdownHeading[] = [];
  $(headingSelector).each((index, node) => {
    const heading = $(node);
    let id = heading.attr("id");
    if (!id) {
      id = `heading-${index + 1}`;
      while (usedIds.has(id)) id += "-";
      usedIds.add(id);
      heading.attr("id", id);
    }
    headings.push({ slug: id, text: heading.text().trim(), depth: Number(heading.attr("aria-level") ?? node.tagName[1]) });
  });
  // Plain text content for full-text search (never raw .typ source or UI chrome).
  const textRoot = $("body").clone();
  textRoot.find("script, style, summary, button, [data-copy-ignore]").remove();
  const searchText = textRoot.text().replace(/\s+/g, " ").trim();

  const styles = $("head style").toArray().map(element => $.html(element)).join("");
  return { html: ($("body").html() ?? "") + styles, headings, imagePaths, searchText, titleHtml: titleHtml ?? undefined, titleId: mainId };
}
