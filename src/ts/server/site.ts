// Site metadata shared by astro.config.mjs and routes.
// Blog settings. Astro's build and integrations are configured separately.
export const blog = {
  url: "https://blog.t0fv404.top/",
  title: "t0fv404's blog",
  description: "t0fv404's blog",
  homeDescription: "t0fv404 的博客文章列表。",
  aboutDescription: "关于 t0fv404 的博客。",
  lang: "zh",
  favicon: "/favicon.ico",
  navigation: [
    { href: "/", label: "Home" },
    { href: "/category/", label: "Category" },
    { href: "/about/", label: "About" },
  ],
  footer: {
    copyright: "© CC BY-SA 4.0 t0fv404",
    credit: { href: "https://github.com/t0fv404/t0fv404.github.io", label: "t0fv404's blog" },
  },
};

// Single source of truth for theme persistence, shared by the <head> anti-flash script and theme.ts.
export const themeStorage: { key: string; area: "sessionStorage" | "localStorage" } = {
  key: "theme-preference",
  area: "sessionStorage",
};

export const themeInitScript = `(() => {
  const root = document.documentElement;
  let theme;
  try { theme = window[${JSON.stringify(themeStorage.area)}].getItem(${JSON.stringify(themeStorage.key)}); } catch {}
  root.dataset.theme = theme || (matchMedia("(prefers-color-scheme: dark)").matches ? "dark" : "light");
})();`;
