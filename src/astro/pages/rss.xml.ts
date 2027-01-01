import rss from "@astrojs/rss";
import type { APIRoute } from "astro";
import { blog } from "../../../site.config";
import { getPostList } from "@server/posts";

export const GET: APIRoute = async (context) => {
  const posts = await getPostList();
  return rss({
    title: blog.title,
    description: blog.description,
    site: context.site ?? blog.url,
    items: posts.map((post) => ({
      title: post.title,
      description: post.description,
      pubDate: new Date(`${post.date}T00:00:00Z`),
      link: post.url,
    })),
  });
};
