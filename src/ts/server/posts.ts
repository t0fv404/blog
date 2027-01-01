import { getCollection, type CollectionEntry } from "astro:content";

type Post = CollectionEntry<"posts">;
export type PostMeta = Post["data"] & { url: string };

export function postUrl(id: string) {
  return `/posts/${id}/`;
}

// Unique valid CSS view-transition name shared by a post card title and its article <h1>.
export function transitionNameForUrl(url: string) {
  return "post-" + encodeURIComponent(url.replace(/\/+$/, "")).replace(/%/g, "_");
}

export async function getPosts() {
  return (await getCollection("posts")).sort((a, b) =>
    b.data.date.localeCompare(a.data.date) || (a.id < b.id ? -1 : a.id > b.id ? 1 : 0));
}

export async function getPostList(): Promise<PostMeta[]> {
  return (await getPosts()).map(({ id, data }) => ({ ...data, url: postUrl(id) }));
}
