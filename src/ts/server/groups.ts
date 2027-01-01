import type { Heading } from "./headings";
import type { PostMeta } from "./posts";
import { blog } from "../../../site.config";

export interface PostGroup {
  posts: PostMeta[];
  sections: (PostGroup & { heading: Heading })[];
}

export const pinnedHeading: Heading = { slug: "group-pinned", text: blog.posts.pinnedLabel, depth: 2 };

export function groupPosts(posts: PostMeta[], by: "date" | "category") {
  const headings: Heading[] = [];
  const usedSlugs = new Set<string>();
  const slugFor = (path: string[]) => {
    const base = "group-" + path.join("-").replace(/\s+/g, "");
    let slug = base;
    for (let n = 2; usedSlugs.has(slug); n++) slug = `${base}-${n}`;
    usedSlugs.add(slug);
    return slug;
  };
  const entries = posts.map(post => ({
    post,
    path: by === "date"
      ? [post.date.slice(0, 4), `${Number(post.date.slice(5, 7))}月`]
      : post.category.split("/").map(part => part.trim()).filter(Boolean),
  }));
  if (by === "date" && posts.some(post => post.pin)) {
    usedSlugs.add(pinnedHeading.slug);
    headings.push(pinnedHeading);
  }

  function group(items: typeof entries, depth = 0, path: string[] = []): PostGroup {
    const posts: PostMeta[] = [];
    const buckets = new Map<string, typeof entries>();
    for (const entry of items) {
      const key = (entry.path.length ? entry.path : [blog.posts.defaultCategory])[depth];
      if (!key) posts.push(entry.post);
      else {
        if (!buckets.has(key)) buckets.set(key, []);
        buckets.get(key)!.push(entry);
      }
    }
    const sorted = [...buckets];
    if (by === "category") sorted.sort(([a], [b]) => a.localeCompare(b));
    return { posts, sections: sorted.map(([text, children]) => {
      const nextPath = [...path, text];
      const heading = { slug: slugFor(nextPath), text, depth: Math.min(6, depth + 2) };
      headings.push(heading);
      return { heading, ...group(children, depth + 1, nextPath) };
    }) };
  }

  const pinned = by === "date" ? posts.filter(post => post.pin) : [];
  const tree = group(by === "date" ? entries.filter(({ post }) => !post.pin) : entries);
  return { tree, headings, pinned };
}
