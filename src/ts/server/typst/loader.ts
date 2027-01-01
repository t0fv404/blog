import { existsSync } from "node:fs";
import { glob, mkdir, readFile } from "node:fs/promises";
import { dirname, isAbsolute, join, posix, relative, sep } from "node:path";
import { fileURLToPath } from "node:url";
import { NodeCompiler, type NodeError } from "@myriaddreamin/typst-ts-node-compiler";
import type { Loader } from "astro/loaders";
import { load } from "cheerio";
import { extractTypstImages } from "./images";
import { prepareTypstPage } from "./html";

const slash = (path: string) => path.split(sep).join("/");
const outside = (path: string) => path === ".." || path.startsWith(`..${sep}`) || isAbsolute(path);

function coverPath(declared: unknown, projectRoot: string, postFile: string) {
  if (typeof declared !== "string" || !declared.trim()) return undefined;
  const value = declared.trim();
  if (value.startsWith("/") && existsSync(join(projectRoot, value))) {
    const rel = posix.relative(slash(dirname(postFile)), slash(join(projectRoot, value)));
    return rel.startsWith(".") ? rel : `./${rel}`;
  }
  return value;
}

function formatSkipReason(compiler: NodeCompiler, project: string, file: string, error: unknown) {
  const nodeError = error as NodeError | undefined;
  if (nodeError && Array.isArray(nodeError.shortDiagnostics)) {
    let list: { path?: string; message: string; range?: { start: { line: number; character: number } } }[];
    try { list = compiler.fetchDiagnostics(nodeError); } catch { list = nodeError.shortDiagnostics; }
    if (list?.length) return list.map(d =>
      `${d.path ? slash(relative(project, d.path)) : file}${d.range ? `:${d.range.start.line + 1}:${d.range.start.character + 1}` : ""}: ${d.message}`
    ).join("\n");
  }
  return `${file}: ${error instanceof Error ? error.message : String(error)}`;
}

// Public Astro Loader contract. Articles live in posts/**/index.typ and standalone
// pages live at posts/*.typ in the same posts/ root, so their globs never overlap.
export function typstLoader(kind: "posts" | "pages", titles: Record<string, string> = {}): Loader {
  const isPost = kind === "posts";
  const entryId = (entry: string) => isPost ? entry.split("/").slice(0, -1).join("/") : entry.slice(0, -4);
  const isEntry = (rel: string) => isPost ? rel.endsWith("/index.typ") : !rel.includes("/") && rel.endsWith(".typ");

  return {
    name: `typst-${kind}`,
    async load({ config, store, parseData, generateDigest, watcher, logger }) {
      const project = fileURLToPath(config.root); // Typst workspace root: /src/typst/* resolves here
      const directory = join(project, "posts");
      const templateDir = join(project, "src/typst");
      const cache = fileURLToPath(new URL("typst-images/", config.cacheDir));
      const cacheRel = slash(relative(project, cache));
      const compiler = NodeCompiler.create({ workspace: project });
      await mkdir(cache, { recursive: true });

      // Templates (src/typst + HTML adapters) are hashed globally; sibling include
      // files (.typ files next to entries, never other entries themselves) are hashed
      // per folder so editing one article's diy.typ never invalidates other articles.
      async function hashFiles(files: string[]) {
        const inputs = await Promise.all(files.map(f => readFile(f, "utf8").catch(() => "")));
        return generateDigest(inputs.join("\u0000"));
      }
      async function computeTemplateDigest() {
        const templateFiles = (await Array.fromAsync(glob("src/typst/**/*.typ", { cwd: project }))).map(rel => slash(rel)).sort();
        return hashFiles([
          ...templateFiles.map(rel => join(project, rel)),
          join(project, "src/ts/server/typst/html.ts"),
          join(project, "src/ts/server/typst/images.ts"),
        ]);
      }
      async function entryIncludeDigest(entry: string, cache: Map<string, Promise<string>>) {
        const parts: string[] = [];
        // Stop before ".": root posts/*.typ files are page entries, never post includes.
        for (let dir = posix.dirname(entry); dir !== "."; dir = posix.dirname(dir)) {
          let pending = cache.get(dir);
          if (!pending) {
            pending = (async () => {
              const names = (await Array.fromAsync(glob("*.typ", { cwd: join(directory, dir) }))).filter(name => name !== "index.typ").sort();
              return hashFiles(names.map(name => join(directory, dir, name)));
            })();
            cache.set(dir, pending);
          }
          parts.push(await pending);
        }
        return parts.join(":");
      }
      let templateDigest = await computeTemplateDigest();

      async function runSync(only?: string[], force = false) {
        const includeCache = new Map<string, Promise<string>>();
        const stale = only ? undefined : new Set(store.keys());
        const targets = only ?? (await Array.fromAsync(glob(isPost ? "**/index.typ" : "*.typ", { cwd: directory }))).sort();
        for (const entry of targets) {
          const id = entryId(entry);
          if (!id) continue;
          stale?.delete(id);
          const file = join(directory, entry);
          const relFilePath = slash(relative(project, file));
          const sourceText = await readFile(file, "utf8").catch(() => undefined);
          if (sourceText === undefined) { store.delete(id); continue; }
          const sourceDigest = generateDigest(`${templateDigest}:${await entryIncludeDigest(entry, includeCache)}:${sourceText}`);
          const existing = store.get(id);
          if (!force && existing?.rendered?.metadata?.sourceDigest === sourceDigest && existing.filePath === relFilePath) continue;
          try {
            const compiled = compiler.compileHtml({ mainFilePath: file, resetRead: true });
            const doc = compiled.result;
            if (!doc) throw compiled.takeError() ?? new Error("Typst did not produce a document");
            const [raw] = compiler.query(doc, { selector: "<blog-entry>", field: "value" }) as Record<string, unknown>[];
            if (isPost && raw?.date == null) { store.delete(id); continue; } // undated note = draft (skip HTML/image export)
            const html = compiler.html(doc);
            if (!html) throw new Error("Typst did not produce HTML");
            const $ = load(extractTypstImages(html, cache, cacheRel, posix.dirname(relFilePath)));
            const title = Object.hasOwn(titles, id) ? titles[id] : doc.title?.trim() || id.split("/").at(-1)!;
            const page = prepareTypstPage($, title);
            const data = await parseData({
              id,
              filePath: relFilePath,
              data: {
                ...raw, title,
                category: raw?.category ?? "未分类",
                date: raw?.date ?? undefined,
                modified: raw?.modified ?? undefined,
                cover: coverPath(raw?.cover, project, file),
                titleHtml: page.titleHtml,
                titleId: page.titleId,
              },
            });
            store.set({
              id, filePath: relFilePath, data,
              body: isPost ? sourceText : undefined,
              digest: generateDigest(JSON.stringify({ data, html: page.html })),
              assetImports: page.imagePaths,
              rendered: { html: page.html, metadata: { headings: page.headings, imagePaths: page.imagePaths, sourceDigest } },
            });
          } catch (error) {
            store.delete(id);
            logger.warn(`已跳过无法编译或校验的${isPost ? "文章" : "页面"} ${relFilePath}：\n${formatSkipReason(compiler, project, relFilePath, error)}`);
          }
        }
        for (const id of stale ?? []) store.delete(id);
        compiler.evictCache(watcher ? 30 : 10);
      }

      await runSync();
      if (!watcher) return;

      // FIFO chain: store digests coalesce duplicate work and keep saves/unlinks in order.
      let queue: Promise<unknown> = Promise.resolve();
      const enqueue = (task: () => Promise<unknown>) =>
        (queue = queue.then(task, task).catch(error => logger.warn(String(error))));
      watcher.add(directory).add(templateDir).on("all", (event, path) => {
        if (!["add", "change", "unlink"].includes(event)) return;
        const inTemplate = !outside(relative(templateDir, path));
        const inDirectory = !outside(relative(directory, path));
        if (!inTemplate && !inDirectory) return;
        if (inTemplate) {
          enqueue(async () => { templateDigest = await computeTemplateDigest(); await runSync(); });
          return;
        }
        const rel = slash(relative(directory, path));
        const nested = rel.includes("/");
        if (isPost ? !nested : nested) return; // posts owns subfolders; pages owns root posts/*.typ
        if (isEntry(rel)) {
          if (event === "unlink") enqueue(async () => { const id = entryId(rel); if (id) store.delete(id); });
          else enqueue(() => runSync([rel], false));
          return;
        }
        // Non-entry sibling file (diy.typ, image): recompile only the owning entry's folder
        // (include digests make unaffected entries skip instantly).
        const force = !rel.endsWith(".typ");
        let ownerDir = posix.dirname(rel);
        while (ownerDir !== "." && !existsSync(join(directory, ownerDir, "index.typ"))) ownerDir = posix.dirname(ownerDir);
        const only = ownerDir !== "." ? [`${ownerDir}/index.typ`] : undefined;
        enqueue(() => runSync(only, force));
      });
    },
  };
}
