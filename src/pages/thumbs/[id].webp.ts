import type { APIRoute } from 'astro';
import { alumniNews } from '../../data/alumni';
import { thumbnail } from '../../data/thumbnail';

export const getStaticPaths = async () =>
  (await Promise.all(alumniNews.map(async (n) => ({ n, image: await thumbnail(n) }))))
    .filter(({ image }) => image)
    .map(({ n }) => ({ params: { id: n.id } }));

export const GET: APIRoute = async ({ params }) => {
  const image = await thumbnail(alumniNews.find((n) => n.id === params.id)!);
  return new Response(new Uint8Array(image!.data), { headers: { 'content-type': 'image/webp' } });
};
