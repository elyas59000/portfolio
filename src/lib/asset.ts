/** Prefixes a file from /public with the site's basePath (static export). */
export const asset = (path: string) => `${process.env.NEXT_PUBLIC_BASE_PATH ?? ""}${path}`;
