/**
 * 화면 확인용 예시 소식. 분류마다 20건입니다.
 * 정식 공개 전에 이 파일을 지우고 alumni.ts의 samples도 뺍니다.
 */
import type { AlumniNews } from './alumni';

const note = '화면을 보여 드리기 위한 예시이며 실제 소식이 아닙니다.';
/** 예시가 기한이 지나 사라지지 않도록 날짜를 빌드하는 날 기준으로 만듭니다. */
const day = (offset: number) => new Date(Date.now() + (9 + offset * 24) * 60 * 60 * 1000).toISOString().slice(0, 10) as `${number}-${number}-${number}`;
const make = <T extends AlumniNews>(titles: string[], build: (title: string, i: number) => T) => titles.map(build);
const base = (kind: string, title: string, i: number) => ({ id: `sample-${kind}-${i + 1}`, date: day(-i), title: `[예시] ${title}`, summary: note });

const youtube = (id: string) => ({ label: '유튜브 영상', url: `https://www.youtube.com/watch?v=${id}`, lang: '영어' });
const instagram = { label: '인스타그램', url: 'https://www.instagram.com/instagram/', lang: '영어' };
const facebook = { label: '페이스북', url: 'https://www.facebook.com/facebook', lang: '영어' };
const linkedin = { label: '링크드인', url: 'https://www.linkedin.com/company/linkedin/', lang: '영어' };

const family = make(
  Array.from({ length: 20 }, (_, i) => `○○○ 교우 ${['결혼', '부친상', '자녀 결혼', '모친상'][i % 4]}`),
  (title, i) => {
    const wedding = i % 2 === 0;
    return {
      ...base('family', title, i),
      category: 'family',
      ceremony: wedding ? { type: '예식', at: `${day(20 - i)}T13:00` } : { type: '발인', at: `${day(2 - Math.ceil(i / 2))}T08:00` },
      details: [wedding ? { label: '장소', value: '○○예식장' } : { label: '빈소', value: '○○병원 장례식장' }],
      links: [{ label: wedding ? '모바일 청첩장' : '모바일 부고', url: 'https://example.com/' }],
    };
  },
);

const jobs = make(
  [
    '○○전자 중국 사업 담당자 채용', '○○은행 베이징 지점 인턴 모집', '○○법무법인 중국법 자문 인력 채용', '○○연구원 중국 경제 연구원 채용', '○○게임 중국 서비스 기획자 채용',
    '○○반도체 공정 엔지니어 채용', '○○무역 상하이 주재원 채용', '○○미디어 중국어 콘텐츠 인턴 모집', '○○자동차 배터리 연구원 채용', '○○증권 중국 주식 분석 인턴 모집',
    '○○물류 한중 운송 담당자 채용', '○○화장품 중국 마케팅 담당자 채용', '○○로봇 소프트웨어 개발자 채용', '○○컨설팅 여름방학 인턴 모집', '○○바이오 인허가 담당자 채용',
    '○○건축사무소 설계 담당자 채용', '○○교육 중국 유학 상담 담당자 채용', '○○투자 심사역 채용', '○○통신 네트워크 엔지니어 채용', '○○재단 한중 교류 사업 담당자 채용',
  ],
  (title, i) => ({
    ...base('jobs', title, i),
    category: 'jobs',
    employment: title.includes('인턴') ? '인턴' : i % 5 === 3 ? '계약직' : '정규직',
    deadline: i % 6 === 5 ? undefined : day(30 - i),
    details: [{ label: '근무지', value: ['서울', '베이징', '상하이', '판교'][i % 4] }],
  }),
);

const activity = make(
  [
    '○○○ 교우, 한중 무역 회사 창업', '○○○ 교우, 한중 교류 공로상 수상', '○○○ 교우, ○○대학 교수 임용', '○○○ 교우, 중국 경제 해설서 출간', '○○○ 교우, 인공지능 회사 투자 유치',
    '○○○ 교우, ○○기업 대표이사 취임', '○○○ 교우, 국제 건축 공모전 입상', '○○○ 교우, 베이징 사무소 개소', '○○○ 교우, 환경 기술 특허 등록', '○○○ 교우, 중국 고전 번역서 출간',
    '○○○ 교우, 한중 스타트업 행사 개최', '○○○ 교우, ○○학회 회장 선출', '○○○ 교우, 로봇 부품 회사 창업', '○○○ 교우, 우수 논문상 수상', '○○○ 교우, 서울 전시회 개최',
    '○○○ 교우, 상하이 매장 개점', '○○○ 교우, ○○연구소 소장 취임', '○○○ 교우, 중국어 교재 출간', '○○○ 교우, 의료 기기 수출 계약', '○○○ 교우, 다큐멘터리 제작',
  ],
  (title, i) => {
    const link = [linkedin, undefined, facebook, youtube('mN0zPOpADL4'), youtube('Y-rmzh0PI3c'), undefined, youtube('SkVqJ1SGeL0'), instagram, undefined, youtube('Z4C82eyhwgU')][i % 10];
    return { ...base('activity', title, i), category: 'activity', links: link && [link] };
  },
);

const content = make(
  [
    '중국 경제 전망 강연', '베이징 유학 생활 영상', '한중 기술 산업 대담', '중국어 학습 채널', '칭화대 캠퍼스 소개 영상',
    '중국 투자 환경 강연', '중국 음식 문화 채널', '한중 관계 방송 출연', '인공지능 입문 강연', '중국 역사 이야기 채널',
    '창업 경험 강연', '중국 도시 여행 기록', '반도체 산업 해설', '중국 법률 상식 강연', '중국 영화 소개 채널',
    '유학 준비 온라인 강연', '중국 건축 답사 기록', '한중 문화 비교 강연', '중국 소비 시장 해설', '재학생 진로 강연',
  ].map((title) => `○○○ 교우의 ${title}`),
  (title, i) => {
    const link = [youtube('aqz-KE-bpKQ'), youtube('WhWc3b3KhnY'), instagram, youtube('_cMxraX_5RE'), facebook, youtube('eRsGyueVLvQ'), youtube('UXqq0ZvbOnk'), linkedin, youtube('pKmSdY56VtY'), youtube('Z4C82eyhwgU')][i % 10];
    return { ...base('content', title, i), category: 'content', links: [link] };
  },
);

const columns = make(
  [
    '칭화에서 보낸 시간', '베이징의 겨울을 기억하며', '중국 산업 현장에서 배운 것', '한중 협력의 다음 과제', '유학을 앞둔 후배에게',
    '칭화의 교훈을 다시 읽다', '중국 창업 5년의 기록', '연구실에서 만난 사람들', '한중 청년 교류의 의미', '베이징에서 서울로 돌아와서',
    '중국 시장을 보는 눈', '도서관에서 보낸 계절', '통역 현장에서 느낀 점', '한중 기술 표준을 생각하며', '첫 직장을 고민하는 후배에게',
    '칭화 체육 정신과 달리기', '중국어로 논문을 쓴다는 것', '주재원 생활을 마치며', '동문회가 주는 힘', '다시 찾은 칭화원',
  ],
  (title, i) => ({
    ...base('columns', title, i),
    category: 'columns',
    author: '○○○(전공, 입학년도)',
    paragraphs: ['기고문 본문은 문단별로 나누어 이 자리에 게재합니다.'],
  }),
);

export const samples: AlumniNews[] = [...family, ...jobs, ...activity, ...content, ...columns];
