import { getPosts, postUrl } from "@server/posts";

// Dev-only full-text index for instant search without Pagefind's post-build index.
// Production search is served by Pagefind in /pagefind/, so content is omitted from static builds.
export async function GET() {
  return Response.json((await getPosts()).map(({ id, body, data: { title, description, category, date } }) => ({
    title, description, category, date, url: postUrl(id),
    ...(import.meta.env.DEV ? { content: body } : {}),
  })));
}
