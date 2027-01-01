import { createHash } from "node:crypto";
import { existsSync, writeFileSync } from "node:fs";
import { join, posix } from "node:path";
import type { CheerioAPI } from "cheerio";
import { blog } from "../../../../site.config";

// Decode Typst's inline data URIs into content-addressed cache files before
// Cheerio runs, so HTML parsing never touches multi-megabyte base64 strings.
// Astro's content image pipeline resolves the rewritten relative paths below.
export function extractTypstImages(html: string, cacheDir: string, cacheRelDir: string, postDirRel: string) {
  return html.replace(/src="data:(image\/[\w.+-]+);base64,([A-Za-z0-9+/=]+)"/g, (match, mime: string, base64: string) => {
    const subtype = mime.toLowerCase().slice("image/".length);
    const extension = subtype === "jpeg" ? "jpg" : subtype === "svg+xml" ? "svg" : subtype;
    if (!/^[a-z0-9]+$/.test(extension)) return match;
    const bytes = Buffer.from(base64, "base64");
    const name = `${createHash("sha256").update(bytes).digest("hex").slice(0, 24)}.${extension}`;
    const file = join(cacheDir, name);
    if (!existsSync(file)) writeFileSync(file, bytes);
    const src = posix.relative(postDirRel, posix.join(cacheRelDir, name));
    return `src="${src.startsWith(".") ? src : `./${src}`}"`;
  });
}

// Tag local images with Astro's official `__ASTRO_IMAGE_` marker (same format as
// @astrojs/markdown-satteri). `render(entry)` then runs `getImage` on them, emitting
// hashed, compressed static assets. Inline data: and remote URLs stay untouched.
export function markAstroImages($: CheerioAPI) {
  const imagePaths = new Set<string>();
  $("img[src]").each((_, node) => {
    const img = $(node);
    const src = img.attr("src")!;
    if (src.startsWith("data:") || /^https?:\/\//i.test(src)) return;
    imagePaths.add(src);
    const props: Record<string, unknown> = { src, alt: img.attr("alt") ?? "", loading: "lazy", decoding: "async" };
    if (src.toLowerCase().endsWith(".svg")) props.format = "svg";
    else if (src.toLowerCase().endsWith(".gif")) props.format = "gif"; // keep animation frames; never flatten to static webp
    else {
      const width = Number(img.attr("width"));
      props.format = "webp";
      const max = blog.posts.maxImageWidth;
      props.width = Math.min(width > 0 ? width : max, max);
    }
    // Drop Typst's fixed pt display width (e.g. width: 250pt) so images render at natural size;
    // .img-scroll handles overflow with local horizontal scrolling instead of shrinking.
    const style = (img.attr("style") ?? "").split(";").map(s => s.trim()).filter(s => s && !/^width\s*:/i.test(s)).join("; ");
    img.removeAttr("src alt width height loading decoding");
    if (style) img.attr("style", style); else img.removeAttr("style");
    img.attr("__ASTRO_IMAGE_", JSON.stringify(props));
  });
  return [...imagePaths];
}
