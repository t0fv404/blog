import { defineConfig } from "astro/config";
import { blog } from "./src/ts/server/site.ts";

export default defineConfig({
  srcDir: "./src/astro",
  publicDir: "./assets",
  site: blog.url,
  output: "static",
  prefetch: false,
  trailingSlash: "always",
  vite: {
    // Mermaid is imported lazily; pre-bundle it so dev never re-optimizes and reloads mid-visit.
    optimizeDeps: { include: ["mermaid"] },
  },
  integrations: [{
    name: "blog-endpoints",
    hooks: {
      "astro:config:setup": ({ injectRoute }) => {
        injectRoute({ pattern: "/rss.xml", entrypoint: "./src/ts/server/rss.ts" });
        injectRoute({ pattern: "/search-index.json", entrypoint: "./src/ts/server/search-index.ts" });
      },
    },
  }],
});
