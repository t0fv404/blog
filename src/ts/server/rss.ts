import rss from "@astrojs/rss";
import type { APIRoute } from "astro";
import { blog } from "./site";
import { getPostList } from "./posts";

export const prerender = true;

export const GET: APIRoute = async (context) => {
  const posts = await getPostList();
  return rss({
    title: blog.title,
    description: blog.description,
    site: context.site ?? blog.url,
    items: posts.map((post) => ({
      title: post.title,
      description: post.description,
      pubDate: post.date ? new Date(`${post.date}T00:00:00Z`) : undefined,
      link: post.url,
    })),
  });
};
