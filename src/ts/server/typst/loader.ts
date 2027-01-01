import { existsSync } from "node:fs";
import { glob, mkdir, readFile } from "node:fs/promises";
import { dirname, isAbsolute, join, posix, relative, sep } from "node:path";
import { fileURLToPath } from "node:url";
import { NodeCompiler, type NodeError } from "@myriaddreamin/typst-ts-node-compiler";
import type { Loader } from "astro/loaders";
import { load } from "cheerio";
import { blog } from "../../../../site.config";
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

function formatError(compiler: NodeCompiler, project: string, file: string, error: unknown) {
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
export function typstLoader(kind: "posts" | "pages"): Loader {
  const isPost = kind === "posts";
  const entryId = (entry: string) => isPost ? posix.dirname(entry) : entry.slice(0, -4);
  const isEntry = (rel: string) => isPost ? rel.endsWith("/index.typ") : !rel.includes("/") && rel.endsWith(".typ");

  return {
    name: `typst-${kind}`,
    async load({ config, store, parseData, generateDigest, watcher, logger }) {
      const project = fileURLToPath(config.root); // Typst workspace root: /src/typst/* resolves here
      const directory = join(project, blog.paths.posts);
      const templateDir = join(project, blog.paths.typst);
      const cache = fileURLToPath(new URL("typst-images/", config.cacheDir));
      const cacheRel = slash(relative(project, cache));
      const compiler = NodeCompiler.create({ workspace: project });
      await mkdir(cache, { recursive: true });

      async function hashFiles(files: string[]) {
        const texts = await Promise.all(files.map(f => readFile(f, "utf8").catch(() => "")));
        return generateDigest(texts.join("\u0000"));
      }
      async function computeTemplateDigest() {
        const templateFiles = (await Array.fromAsync(glob(`${slash(blog.paths.typst)}/**/*.typ`, { cwd: project }))).sort();
        return hashFiles([
          ...templateFiles.map(rel => join(project, rel)),
          join(project, "src/ts/server/typst/loader.ts"),
          join(project, "src/ts/server/typst/html.ts"),
          join(project, "src/ts/server/typst/images.ts"),
        ]);
      }
      // Input digest: article source + sibling .typ includes in its own folder + global templates.
      // Stored in Astro's native entry.digest so unchanged entries skip Typst compilation.
      async function inputDigest(entry: string, sourceText: string) {
        if (!isPost) return generateDigest(`${templateDigest}\u0000${sourceText}`);
        const dir = join(directory, posix.dirname(entry));
        const siblings = (await Array.fromAsync(glob("*.typ", { cwd: dir }))).filter(name => name !== "index.typ").sort();
        const includeTexts = await Promise.all(siblings.map(name => readFile(join(dir, name), "utf8").catch(() => "")));
        return generateDigest([templateDigest, ...includeTexts, sourceText].join("\u0000"));
      }
      let templateDigest = await computeTemplateDigest();

      async function runSync(only?: string[], force = false) {
        const stale = only ? undefined : new Set(store.keys());
        const targets = only ?? (await Array.fromAsync(glob(isPost ? "**/index.typ" : "*.typ", { cwd: directory }))).sort();
        for (const entry of targets) {
          const id = entryId(entry);
          if (!id || id === ".") continue;
          stale?.delete(id);
          const file = join(directory, entry);
          const relFilePath = slash(relative(project, file));
          const sourceText = await readFile(file, "utf8").catch(() => undefined);
          if (sourceText === undefined) { store.delete(id); continue; }
          // Convention: wrapping with `template` marks a finished article/page intended for publishing;
          // raw .typ files without it (and dated-less posts) are treated as drafts.
          const isDraftSource = !sourceText.includes("template");
          try {
            const digest = await inputDigest(entry, sourceText);
            const existing = store.get(id);
            if (!force && existing?.digest === digest && existing.filePath === relFilePath) continue;
            const compiled = compiler.compileHtml({ mainFilePath: file, resetRead: true });
            const doc = compiled.result;
            if (!doc) throw compiled.takeError() ?? new Error("Typst did not produce a document");
            const [raw] = compiler.query(doc, { selector: "<blog-entry>", field: "value" }) as Record<string, unknown>[];
            if (isPost && raw?.date == null) { store.delete(id); continue; } // undated note = draft
            const html = compiler.html(doc);
            if (!html) throw new Error("Typst did not produce a document");
            const $ = load(extractTypstImages(html, cache, cacheRel, posix.dirname(relFilePath)));
            const title = doc.title?.trim() || id.split("/").at(-1)!;
            const page = await prepareTypstPage($, title);
            const data = await parseData({
              id,
              filePath: relFilePath,
              data: {
                ...raw, title,
                category: raw?.category ?? undefined,
                date: raw?.date ?? undefined,
                modified: raw?.modified ?? undefined,
                cover: coverPath(raw?.cover, project, file),
              },
            });
            store.set({
              id, filePath: relFilePath, data,
              body: isPost ? page.searchText : undefined, // plain text for dev search (not .typ source)
              digest,
              assetImports: page.imagePaths,
              rendered: {
                html: page.html,
                metadata: {
                  headings: page.headings, imagePaths: page.imagePaths,
                  titleHtml: page.titleHtml, titleId: page.titleId,
                },
              },
            });
          } catch (error) {
            store.delete(id);
            const reason = formatError(compiler, project, relFilePath, error);
            const failBuild = !isDraftSource && blog.posts.failOnBuildError && import.meta.env.PROD;
            logger[failBuild ? "error" : "warn"](`${failBuild ? "构建中止（正式文章编译失败）" : `已跳过${isPost ? "文章" : "页面"}`} ${relFilePath}：\n${reason}`);
            if (failBuild) throw new Error(`${relFilePath} 编译或字段校验失败：\n${reason}`, { cause: error });
          }
        }
        for (const id of stale ?? []) store.delete(id);
        compiler.evictCache(watcher ? 30 : 10);
      }

      await runSync();
      if (!watcher) return;

      // FIFO chain: store digests skip unchanged entries and keep saves/unlinks in order.
      // Editing a sibling .typ does a fast digest pass (~20ms) that only recompiles its owners;
      // editing non-.typ assets (images) forces a re-export to refresh embedded base64 images.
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
        enqueue(() => isEntry(rel) ? runSync([rel]) : runSync(undefined, !rel.endsWith(".typ")));
      });
    },
  };
}
