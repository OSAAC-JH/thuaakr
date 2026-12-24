import raw from './feed.json';

/** 모교소식 하위 메뉴와 피드 category의 연결 (docs/sitemap.md). groups는 화면 안의 구분입니다. */
export const sections = [
  { slug: 'news', title: '뉴스·연구', lead: '칭화대학의 주요 소식과 연구 성과를 전합니다.', groups: { campus: '모교 뉴스', research: '최신 연구' } },
  { slug: 'events', title: '행사·공지', lead: '모교에서 열리는 행사와 교우에게 필요한 공지를 전합니다.', groups: { events: '행사·포럼', notice: '공지·안내' } },
  { slug: 'alumni', title: '동문회 소식', lead: '칭화교우총회와 세계 각지 동문회의 활동을 전합니다.', groups: { alumni: '동문회 소식' } },
  { slug: 'heritage', title: '역사·인물', lead: '칭화대학의 역사와 칭화인의 이야기를 전합니다.', groups: { heritage: '역사·인물' } },
  { slug: 'admissions', title: '입학·유학', lead: '국제학생 모집과 유학 생활에 관한 학교 공지를 전합니다.', groups: { ug_adm: '본과', grad_adm: '연구생', is_notice: '국제처 공지' } },
] as const satisfies { slug: string; title: string; lead: string; groups: Record<string, string> }[];

export interface FeedItem {
  id: string;
  category: string;
  badge: string;
  date: string;
  title_ko: string;
  summary_ko: string;
  /** 원문 제목 */
  title_zh: string;
  url: string;
  /** 원문이 영어일 때만 'en' */
  lang?: string;
}

const inSection = (item: FeedItem, section: (typeof sections)[number]) => item.category in section.groups;

export const sectionOf = (item: FeedItem) => sections.find((s) => inSection(item, s))?.title ?? '모교소식';

export const feed: FeedItem[] = [...(raw as FeedItem[])].sort((a, b) => b.date.localeCompare(a.date));

/** 홈에 표시할 분류별 최신 글 1건 */
export const highlights = feed.filter((item, i) => feed.findIndex((other) => sectionOf(other) === sectionOf(item)) === i);

export const shortcuts = [
  ['학사일정', 'https://www.tsinghua.edu.cn/zjqh/syxx/qhxl.htm'],
  ['캠퍼스 방문', 'https://www.tsinghua.edu.cn/fk.htm'],
  ['교내 셔틀', 'https://www.tsinghua.edu.cn/zjqh/syxx/xyjt.htm'],
  ['캠퍼스 지도', 'https://www.tsinghua.edu.cn/zjqh/xyfg/xydt.htm'],
];
