import { createHash } from "node:crypto";
import { existsSync, writeFileSync } from "node:fs";
import { join, posix } from "node:path";
import type { CheerioAPI } from "cheerio";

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
  const counts = new Map<string, number>();
  const imagePaths = new Set<string>();
  $("img[src]").each((_, node) => {
    const img = $(node);
    const src = img.attr("src")!;
    if (src.startsWith("data:") || /^https?:\/\//i.test(src)) return;
    imagePaths.add(src);
    const index = counts.get(src) ?? 0;
    counts.set(src, index + 1);
    const props: Record<string, unknown> = { src, alt: img.attr("alt") ?? "", index, loading: "lazy", decoding: "async" };
    if (src.toLowerCase().endsWith(".svg")) props.format = "svg";
    else if (src.toLowerCase().endsWith(".gif")) props.format = "gif"; // keep animation frames; never flatten to static webp
    else {
      const width = Number(img.attr("width"));
      props.format = "webp";
      props.width = Math.min(width > 0 ? width : 1600, 1600);
    }
    img.removeAttr("src alt width height loading decoding").attr("__ASTRO_IMAGE_", JSON.stringify(props));
  });
  return [...imagePaths];
}
