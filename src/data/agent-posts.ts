/** 에이전트가 등록하고 검수를 통과한 글(docs/agent-post.md). 비공개 저장소의 posts/<id>.json을 빌드할 때 읽습니다. */
import { existsSync, readdirSync, readFileSync } from 'node:fs';
import type { AlumniNews } from './alumni';

const text = (v: unknown, max: number): v is string => typeof v === 'string' && v.trim() !== '' && v.length <= max;
const day = (v: unknown): v is `${number}-${number}-${number}` =>
  typeof v === 'string' && /^\d{4}-\d{2}-\d{2}$/.test(v) && !Number.isNaN(Date.parse(v)) && new Date(v).toISOString().startsWith(v);
const https = (v: unknown) => text(v, 2000) && URL.canParse(v) && new URL(v).protocol === 'https:';

/** 허용한 항목만 골라 담습니다. 형식에 맞지 않으면 이유를 던집니다. */
export function parsePost(id: string, raw: any): AlumniNews {
  const need = (ok: boolean, field: string) => { if (!ok) throw new Error(`${field} 확인 필요`); };
  need(/^(?!\d+$)[a-z0-9-]{1,80}$/.test(id), 'id');
  const { category, author, date, title, summary, paragraphs, links = [], employment, deadline } = raw ?? {};
  need(text(author, 50), 'author');
  need(day(date), 'date');
  need(text(title, 100), 'title');
  need(summary === undefined || text(summary, 300), 'summary');
  need(paragraphs === undefined || (Array.isArray(paragraphs) && paragraphs.every((p) => text(p, 10000)) && paragraphs.join('').length <= 10000), 'paragraphs');
  need(Array.isArray(links) && links.length <= 5 && links.every((l) => text(l?.label, 50) && https(l?.url)), 'links');
  const base = { id, date, title, summary, paragraphs, links: links.map((l: any) => ({ label: l.label as string, url: l.url as string })) };
  if (category === 'columns') {
    need(paragraphs?.length > 0, 'paragraphs');
    return { ...base, category, author };
  }
  if (category === 'jobs') {
    need(['정규직', '계약직', '인턴'].includes(employment), 'employment');
    need(deadline === undefined || day(deadline), 'deadline');
    return { ...base, category, employment, deadline };
  }
  if (category === 'content') need(links.length > 0, 'links');
  else need(category === 'activity', 'category');
  return { ...base, category };
}

/** 폴더를 지정했는데 없으면 빌드를 멈춰 이전 배포를 유지합니다. 잘못된 글은 그 글만 뺍니다. */
export function readPosts(dir: string | undefined): AlumniNews[] {
  if (!dir) return [];
  if (!existsSync(dir)) throw new Error(`게시물 폴더 없음: ${dir}`);
  return readdirSync(dir).filter((f) => f.endsWith('.json')).flatMap((f) => {
    try {
      return [parsePost(f.slice(0, -5), JSON.parse(readFileSync(`${dir}/${f}`, 'utf8')))];
    } catch (e) {
      console.warn(`게시물 제외 ${f}: ${(e as Error).message}`);
      return [];
    }
  });
}
