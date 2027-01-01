import { defineConfig } from "astro/config";
import { blog } from "./site.config.ts";

export default defineConfig({
  srcDir: "./src/astro",
  publicDir: "./assets",
  site: blog.url,
  trailingSlash: "always",
  prefetch: false, // 禁止 ClientRouter 悬停/点击预取页面
  vite: {
    // Mermaid is imported lazily; pre-bundle it so dev never re-optimizes and reloads mid-visit.
    optimizeDeps: { include: ["mermaid"] },
  },
});
