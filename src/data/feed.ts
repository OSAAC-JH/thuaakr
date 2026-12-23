import raw from './feed.json';

/** 모교소식 하위 메뉴와 피드 category의 연결 (docs/sitemap.md) */
export const sections = {
  '뉴스·연구': ['campus', 'research'],
  '행사·공지': ['events', 'notice'],
  '동문회 소식': ['alumni'],
  '역사·인물': ['heritage'],
  '입학·유학': ['ug_adm', 'grad_adm', 'is_notice'],
} as const;

export interface FeedItem {
  id: string;
  category: string;
  badge: string;
  date: string;
  title_ko: string;
  summary_ko: string;
  title_zh: string;
  url: string;
}

export const sectionOf = (category: string) =>
  Object.entries(sections).find(([, keys]) => (keys as readonly string[]).includes(category))?.[0] ?? '모교소식';

export const feed: FeedItem[] = [...raw].sort((a, b) => b.date.localeCompare(a.date));
