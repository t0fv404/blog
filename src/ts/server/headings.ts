import type { MarkdownHeading } from "astro";

export type Heading = MarkdownHeading;

export interface HeadingBranch extends Heading {
  children: HeadingBranch[];
}

export function headingTree(headings: Heading[]): HeadingBranch[] {
  const root: HeadingBranch[] = [];
  const stack: HeadingBranch[] = [];
  for (const heading of headings) {
    while ((stack.at(-1)?.depth ?? 0) >= heading.depth) stack.pop();
    const branch: HeadingBranch = { ...heading, children: [] };
    (stack.at(-1)?.children ?? root).push(branch);
    stack.push(branch);
  }
  return root;
}
