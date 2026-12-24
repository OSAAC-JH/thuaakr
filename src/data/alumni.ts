/**
 * 동문 소식. 분류마다 최신 글을 위에 적습니다. 글이 없는 분류는 '등록된 글이 없습니다'로 나옵니다.
 * 이 저장소는 공개되어 있고 지운 글도 기록에 남습니다. 본인(부고는 유족)이 게재에 동의한 내용만 올리고,
 * 개인 연락처, 계좌번호, 생년월일은 넣지 마세요.
 */
export const categories = [
  { id: 'family', name: '경조사', summary: '결혼, 부고 등 동문의 경조사' },
  { id: 'jobs', name: '채용공고', summary: '동문이 재직하거나 운영하는 회사의 채용 소식' },
  { id: 'activity', name: '사업·성과', summary: '동문의 창업과 사업, 취임, 수상, 출간 등' },
] as const;

export interface AlumniNews {
  /** 공유 주소(/news/alumni/#id)에 쓰는 영문 이름. 한번 공개하면 바꾸지 않습니다. */
  id: string;
  category: (typeof categories)[number]['id'];
  /** 게재일. 2027-03-20 */
  date: string;
  title: string;
  summary?: string;
  /** 일시·장소, 회사·마감일 등 */
  details?: { label: string; value: string }[];
  /** 채용 페이지, 관련 기사 등. lang에는 한국어가 아닐 때 언어를 적습니다. */
  link?: { label: string; url: string; lang?: string };
}

/** '[예시]' 소식은 화면 확인용입니다. 정식 공개 전에 지웁니다. */
const sample = '화면을 보여 드리기 위한 예시이며 실제 소식이 아닙니다.';
export const alumniNews: AlumniNews[] = [
  {
    id: 'sample-wedding',
    category: 'family',
    date: '2026-12-23',
    title: '[예시] ○○○ 교우 결혼',
    summary: sample,
    details: [{ label: '일시', value: '○월 ○일 ○요일 ○시' }, { label: '장소', value: '○○예식장' }],
  },
  {
    id: 'sample-obituary',
    category: 'family',
    date: '2026-12-15',
    title: '[예시] ○○○ 교우 부친상',
    summary: sample,
    details: [{ label: '빈소', value: '○○병원 장례식장' }, { label: '발인', value: '○월 ○일 ○시' }],
  },
  {
    id: 'sample-job',
    category: 'jobs',
    date: '2026-12-21',
    title: '[예시] ○○회사 중국 사업 담당자 채용',
    summary: sample,
    details: [{ label: '근무지', value: '서울' }, { label: '마감', value: '○월 ○일' }],
  },
  {
    id: 'sample-business',
    category: 'activity',
    date: '2026-12-18',
    title: '[예시] ○○○ 교우, 한중 무역 회사 창업',
    summary: sample,
  },
];
