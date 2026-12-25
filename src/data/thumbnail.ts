/**
 * 갤러리 썸네일. 빌드할 때 링크의 대표 이미지를 받아 사이트 파일로 저장합니다.
 * 방문자의 브라우저는 유튜브 등에 접속하지 않으므로 중국에서도 보입니다.
 * 받은 이미지는 .cache/thumbs/에 보관하고, 다시 받지 못하면 보관한 이미지를 씁니다.
 */
import { createHash } from 'node:crypto';
import { mkdir, readFile, stat, writeFile } from 'node:fs/promises';
import { basename, join } from 'node:path';
import sharp from 'sharp';
import type { AlumniNews } from './alumni';

export interface Thumbnail { data: Buffer; width: number; height: number }

const services = ['youtube.com', 'youtu.be', 'instagram.com', 'linkedin.com', 'facebook.com'];
const cacheDir = join(process.cwd(), '.cache', 'thumbs');
const REFRESH = 7 * 24 * 60 * 60 * 1000;

const isService = (url: string) => {
  const { protocol, hostname } = new URL(url);
  return protocol === 'https:' && services.some((s) => hostname === s || hostname.endsWith(`.${s}`));
};
const get = async (url: string) => {
  const res = await fetch(url, {
    headers: { 'user-agent': 'Mozilla/5.0 (compatible; LinkPreview/1.0)', 'accept-language': 'ko' },
    signal: AbortSignal.timeout(10_000),
  });
  if (!res.ok) throw new Error(`HTTP ${res.status}`);
  return res;
};
const toWebp = async (input: ArrayBuffer | Buffer): Promise<Thumbnail> => {
  const { data, info } = await sharp(input).rotate().resize({ width: 800, height: 800, fit: 'inside', withoutEnlargement: true }).webp({ quality: 80 }).toBuffer({ resolveWithObject: true });
  return { data, width: info.width, height: info.height };
};

const youtubeId = (url: string) => {
  const { hostname, pathname, searchParams } = new URL(url);
  const id = hostname === 'youtu.be' ? pathname.slice(1) : searchParams.get('v') ?? pathname.match(/^\/(?:shorts|live|embed)\/([^/]+)/)?.[1];
  return id && /^[\w-]{11}$/.test(id) ? id : undefined;
};
const download = async (url: string) => {
  const video = youtubeId(url);
  if (video) {
    const image = (name: string) => get(`https://i.ytimg.com/vi/${video}/${name}.jpg`);
    return toWebp(await (await image('maxresdefault').catch(() => image('hqdefault'))).arrayBuffer());
  }
  const page = await get(url);
  if (/\/(login|authwall|checkpoint|accounts)\b/.test(new URL(page.url).pathname)) throw new Error('로그인 화면으로 이동');
  const tag = (await page.text()).match(/<meta[^>]*property="og:image"[^>]*>/)?.[0];
  const src = tag?.match(/content="([^"]+)"/)?.[1].replaceAll('&amp;', '&');
  if (!src?.startsWith('https://')) throw new Error('대표 이미지 없음');
  return toWebp(await (await get(src)).arrayBuffer());
};

const load = async (n: AlumniNews): Promise<Thumbnail | undefined> => {
  if (n.category !== 'activity' && n.category !== 'content') return undefined;
  if (n.image) return toWebp(await readFile(join(process.cwd(), 'resources', 'alumni', basename(n.image))));
  const url = n.links?.find((l) => isService(l.url))?.url;
  if (!url) return undefined;

  if (!byUrl.has(url)) byUrl.set(url, fromUrl(url, n.id));
  return byUrl.get(url);
};
/** 같은 주소를 여러 글에서 써도 한 번만 받습니다. */
const byUrl = new Map<string, Promise<Thumbnail | undefined>>();
const fromUrl = async (url: string, id: string): Promise<Thumbnail | undefined> => {
  const file = join(cacheDir, `${createHash('sha256').update(url).digest('hex').slice(0, 24)}.webp`);
  const saved = await stat(file).catch(() => undefined);
  if (!saved || Date.now() - saved.mtimeMs > REFRESH) {
    try {
      const fresh = await download(url);
      await mkdir(cacheDir, { recursive: true });
      await writeFile(file, fresh.data);
      return fresh;
    } catch (error) {
      console.warn(`[썸네일] ${id}: ${(error as Error).message}. ${saved ? '보관한 이미지 사용' : '글자 표지로 대체'}`);
    }
  }
  return saved && toWebp(await readFile(file));
};

const loaded = new Map<string, Promise<Thumbnail | undefined>>();
export const thumbnail = (n: AlumniNews) => {
  if (!loaded.has(n.id)) loaded.set(n.id, load(n));
  return loaded.get(n.id)!;
};
