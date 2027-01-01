export const blog = {
  url: "https://blog.t0fv404.top/", // 站点完整 URL（构建 site、RSS 链接使用）
  title: "t0fv404's blog", // 站点名（浏览器标题后缀、RSS 标题）
  description: "t0fv404's blog", // 默认 SEO/RSS 描述
  homeDescription: "t0fv404 的博客文章列表。", // 首页 meta description
  author: "t0fv404", // 默认作者（<meta name="author">）
  lang: "zh", // <html lang>（Pagefind 也据此识别索引语言）
  favicon: "/favicon.ico",
  navigation: [ // 顶部导航链接
    { href: "/", label: "Home" },
    { href: "/category/", label: "Category" },
    { href: "/about/", label: "About" },
  ],
  footer: {
    copyright: "© CC BY-SA 4.0 t0fv404",
    credit: { href: "https://github.com/t0fv404/t0fv404.github.io", label: "t0fv404's blog" },
  },
  theme: {
    storageKey: "theme-preference", // 主题偏好的存储键名
    storage: "localStorage", // "localStorage"（跨标签页/重启记住）或 "sessionStorage"（仅当前标签页）
  },
  paths: {
    posts: "posts", // 内容根目录：posts/**/index.typ 是文章，posts/*.typ 是独立页面（如 about/404）
    typst: "src/typst", // Typst 公共模板目录（其中 .typ 修改会触发全量重编）
  },
  posts: {
    defaultCategory: "未分类", // 文章未填 category 时的默认分类
    pinnedLabel: "置顶", // 首页置顶分组标题
    footnotesHeading: "注释", // 文末自动插入的脚注标题（会出现在目录中）
    maxImageWidth: 1600, // 正文普通位图转 webp 的最大宽度（px）；svg/gif 原样保留
    // true：使用了 template 的文章编译失败或字段校验失败时，astro build 直接报错阻止发布（避免线上悄悄丢文章）；
    // false：退回旧行为，只警告并跳过坏文章。本地 dev 与未使用 template 的草稿始终只跳过不报错。
    failOnBuildError: true,
  },
} as const;
