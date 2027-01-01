import { defineCollection, type SchemaContext } from "astro:content";
import { z } from "astro/zod";
import { typstLoader } from "../ts/server/typst/loader";

const entrySchema = ({ image }: SchemaContext) => z.object({
  title: z.string(),
  description: z.string(),
  category: z.string(),
  pin: z.boolean(),
  date: z.iso.date().optional(),
  modified: z.iso.date().optional(),
  cover: image().optional(),
  coverAlt: z.string().default(""),
  titleHtml: z.string().optional(),
  titleId: z.string(),
});

export const collections = {
  posts: defineCollection({ loader: typstLoader("posts"), schema: ctx => entrySchema(ctx).extend({ date: z.iso.date() }) }),
  pages: defineCollection({
    loader: typstLoader("pages", { about: "关于", "404": "404 - 页面未找到" }),
    schema: entrySchema,
  }),
};
