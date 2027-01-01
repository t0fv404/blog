# t0fv's blog

用 Typst 写文章、用 Astro 生成静态网页的个人博客。

## 运行

安装 Node.js **22.18+**（原生支持 `astro.config.mjs` 直接导入 `.ts` 配置），然后运行：

```sh
npm ci           # 安装 Astro、Typst Node 编译器和 Pagefind
npm run dev      # 本地开发
npm run check    # 类型检查
npm run build    # 生成 dist/，包括搜索索引
npm run preview  # 预览构建产物
```

## 配置

站点配置集中在根目录的 **`site.config.ts`**（纯数据文件）：

- 站点 URL、标题、描述、作者、`lang`、favicon、顶部导航、页脚版权与链接
- 主题存储（`localStorage` / `sessionStorage` 与键名）
- 内容目录（`posts`、`src/typst`）、默认分类、置顶/脚注标题文案、正文图片最大宽度
- 发布防呆开关 `posts.failOnBuildError`

其他外观/排版文件：

- `src/css/base.css`：样式
- `src/typst/site.typ`：Typst 模板默认参数与排版规则
- `src/astro/content.config.ts`：文章/页面 frontmatter 的 Zod 字段校验规则
- `astro.config.mjs`：Astro 构建配置
- `assets/`：原样复制到网站根目录的静态文件

## 编写与发布文章

- **正式文章**：放在 `posts/<分类或目录>/<名字>/index.typ`，使用 `template` 模板并填写 `date`。对应网址 `/posts/<分类或目录>/<名字>/`。
- **独立页面**：放在 `posts/<名字>.typ`（根级 `.typ`），同样使用 `template`，对应网址 `/<名字>/`（如 `about.typ` → `/about/`）。
- **草稿**：不写 `date`，或者不套 `template`，构建时会自动跳过、不发布。

文章模板：

```typ
#import "/src/typst/site.typ": template

#show: template.with(
  title: "第一篇文章",
  description: "用于文章列表和 RSS 的摘要。",
  date: datetime(year: 2026, month: 11, day: 30),
  category: "language/Typst",
  // pin: true,
  // cover: "cover.webp",
  // cover-alt: "封面描述",
  // modified: datetime(year: 2026, month: 12, day: 1),
)

这里开始写文章。
```
