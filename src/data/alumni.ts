/**
 * 동문 소식. 최신 글을 위에 적습니다. 글이 없는 분류는 '등록된 글이 없습니다'로 나옵니다.
 * 이 저장소는 공개되어 있고 지운 글도 기록에 남습니다. 본인(부고는 유족)이 게재에 동의한 내용만 올리고,
 * 개인 연락처, 계좌번호, 생년월일은 넣지 마세요.
 */
export const categories = [
  { id: 'family', name: '경조사', view: 'board', summary: '결혼, 부고 등 동문의 경조사' },
  { id: 'jobs', name: '채용공고', view: 'board', summary: '동문이 재직하거나 운영하는 회사의 정규직, 계약직, 인턴 채용' },
  { id: 'activity', name: '사업·성과', view: 'gallery', summary: '동문의 창업과 사업, 취임, 수상, 출간 등' },
  { id: 'content', name: '강연·콘텐츠', view: 'gallery', summary: '강연, 방송, 유튜브·소셜미디어 등 동문의 활동' },
  { id: 'columns', name: '기고문', view: 'board', summary: '동문이 쓴 칼럼과 에세이' },
] as const;
export type Category = (typeof categories)[number];

interface NewsBase {
  /** 글 주소(/news/alumni/분류/id/)에 쓰는 영문 이름. 한번 공개하면 바꾸지 않습니다. */
  id: string;
  /** 게재일. 2027-03-20 */
  date: string;
  title: string;
  summary?: string;
  /** 본문. 문단마다 한 항목 */
  paragraphs?: string[];
  /** 장소, 근무지 등 */
  details?: { label: string; value: string }[];
  /** 모바일 청첩장·부고, 채용 페이지, 기사, 채널 등. lang에는 한국어가 아닐 때 언어를 적습니다. */
  links?: { label: string; url: string; lang?: string }[];
}
/** 경조사는 예식·발인 일시를 반드시 적습니다. 72시간이 지나면 링크가, 30일이 지나면 글이 자동으로 빠집니다. */
interface FamilyNews extends NewsBase {
  category: 'family';
  /** at은 한국 시간. 2027-03-20T13:00 */
  ceremony: { type: '예식' | '발인'; at: `${number}-${number}-${number}T${number}:${number}` };
}
/** 마감일(deadline)이 지나면 글이 자동으로 빠집니다. 상시 채용이면 적지 않습니다. */
interface JobNews extends NewsBase {
  category: 'jobs';
  employment: '정규직' | '계약직' | '인턴';
  deadline?: `${number}-${number}-${number}`;
}
/**
 * 갤러리 글. links에 유튜브, 인스타그램, 링크드인, 페이스북 주소가 있으면 첫 번째 주소에서 썸네일을 가져옵니다.
 * 가져오지 못하거나 다른 사진을 쓰려면 resources/alumni/에 파일을 넣고 image에 파일 이름을 적습니다.
 */
interface GalleryNews extends NewsBase {
  category: 'activity' | 'content';
  image?: string;
}
interface ColumnNews extends NewsBase {
  category: 'columns';
  author: string;
}
export type AlumniNews = FamilyNews | JobNews | GalleryNews | ColumnNews;

const HOUR = 60 * 60 * 1000;
const time = (n: AlumniNews, text: string) => {
  const at = Date.parse(`${text}+09:00`);
  if (Number.isNaN(at)) throw new Error(`동문 소식 '${n.id}'의 날짜 형식 오류: ${text}`);
  return at;
};
/** 링크를 내리는 시각(밀리초). 경조사가 아니면 undefined */
export const linkExpiry = (n: AlumniNews) => n.category === 'family' ? time(n, `${n.ceremony.at}:00`) + 72 * HOUR : undefined;
/** 글을 내리는 시각(밀리초). 계속 두는 글이면 undefined */
export const postExpiry = (n: AlumniNews) => {
  if (n.category === 'family') return time(n, `${n.ceremony.at}:00`) + 30 * 24 * HOUR;
  if (n.category === 'jobs' && n.deadline) return time(n, `${n.deadline}T00:00:00`) + 24 * HOUR;
  return undefined;
};

/** 목록에 작게 표시하는 핵심 정보 */
export const keyInfo = (n: AlumniNews): string[] => {
  if (n.category === 'family') return [`${n.ceremony.type} ${n.ceremony.at.replaceAll('-', '.').replace('T', ' ')}`];
  if (n.category === 'jobs') return [n.employment, n.deadline ? `마감 ${n.deadline.replaceAll('-', '.')}` : '상시 채용'];
  if (n.category === 'columns') return [n.author];
  return [];
};

/** '[예시]' 소식은 화면 확인용입니다. 정식 공개 전에 지웁니다. */
const sample = '화면을 보여 드리기 위한 예시이며 실제 소식이 아닙니다.';
const all: AlumniNews[] = [
  {
    id: 'sample-wedding',
    category: 'family',
    date: '2026-12-23',
    title: '[예시] ○○○ 교우 결혼',
    summary: sample,
    ceremony: { type: '예식', at: '2027-01-09T13:00' },
    details: [{ label: '장소', value: '○○예식장' }],
    links: [{ label: '모바일 청첩장', url: 'https://example.com/' }],
  },
  {
    id: 'sample-obituary',
    category: 'family',
    date: '2026-12-15',
    title: '[예시] ○○○ 교우 부친상',
    summary: sample,
    ceremony: { type: '발인', at: '2026-12-17T08:00' },
    details: [{ label: '빈소', value: '○○병원 장례식장' }],
    links: [{ label: '모바일 부고', url: 'https://example.com/' }],
  },
  {
    id: 'sample-job',
    category: 'jobs',
    date: '2026-12-21',
    title: '[예시] ○○회사 중국 사업 담당자 채용',
    summary: sample,
    employment: '정규직',
    deadline: '2027-01-31',
    details: [{ label: '근무지', value: '서울' }],
  },
  {
    id: 'sample-intern',
    category: 'jobs',
    date: '2026-12-19',
    title: '[예시] ○○회사 여름방학 인턴 모집',
    summary: sample,
    employment: '인턴',
    details: [{ label: '근무지', value: '베이징' }],
  },
  {
    id: 'sample-business',
    category: 'activity',
    date: '2026-12-18',
    title: '[예시] ○○○ 교우, 한중 무역 회사 창업',
    summary: sample,
    links: [{ label: '회사 링크드인', url: 'https://www.linkedin.com/company/linkedin/', lang: '영어' }],
  },
  {
    id: 'sample-award',
    category: 'activity',
    date: '2026-12-10',
    title: '[예시] ○○○ 교우, 한중 교류 공로상 수상',
    summary: sample,
  },
  {
    id: 'sample-youtube',
    category: 'content',
    date: '2026-12-22',
    title: '[예시] ○○○ 교우의 유튜브 영상',
    summary: sample,
    links: [{ label: '유튜브 영상', url: 'https://www.youtube.com/watch?v=aqz-KE-bpKQ', lang: '영어' }],
  },
  {
    id: 'sample-instagram',
    category: 'content',
    date: '2026-12-20',
    title: '[예시] ○○○ 교우의 인스타그램',
    summary: sample,
    links: [{ label: '인스타그램', url: 'https://www.instagram.com/instagram/', lang: '영어' }],
  },
  {
    id: 'sample-facebook',
    category: 'content',
    date: '2026-12-16',
    title: '[예시] ○○○ 교우의 페이스북 페이지',
    summary: sample,
    links: [{ label: '페이스북', url: 'https://www.facebook.com/facebook', lang: '영어' }],
  },
  {
    id: 'sample-column',
    category: 'columns',
    date: '2026-12-14',
    title: '[예시] 칭화에서 보낸 시간',
    author: '○○○(전공, 입학년도)',
    paragraphs: [sample, '기고문 본문은 문단별로 나누어 이 자리에 게재합니다.'],
  },
];

for (const [i, n] of all.entries()) {
  // 숫자로만 된 이름은 목록의 쪽 번호와 주소가 겹칩니다.
  if (!/^(?!\d+$)[a-z0-9-]+$/.test(n.id)) throw new Error(`동문 소식 id 형식 오류: ${n.id}`);
  if (all.findIndex((m) => m.id === n.id) !== i) throw new Error(`동문 소식 id 중복: ${n.id}`);
}
/** 기한이 지나지 않은 글. 최신순 */
export const alumniNews = all
  .filter((n) => Date.now() < (postExpiry(n) ?? Infinity))
  .sort((a, b) => b.date.localeCompare(a.date));
