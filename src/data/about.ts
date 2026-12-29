/**
 * 교우회 소개 페이지의 내용입니다. 값이 비어 있으면 화면에 '준비 중'으로 나옵니다.
 * 이 저장소는 공개되어 있으니, 본인이 공개에 동의한 이름과 연락처만 넣으세요.
 */

/** 교우회 소개 페이지의 목차. id는 본문 section의 id와 같아야 합니다. */
export const sections = [
  ['greeting', '회장 인사말'],
  ['purpose', '설립 목적'],
  ['history', '연혁'],
  ['organization', '조직도'],
  ['bylaws', '회칙'],
  ['contact', '연락처'],
];

export const greeting = {
  /** 문단마다 한 항목 */
  paragraphs: [] as string[],
  /** 예: '칭화대학 한국교우회 회장 홍길동' */
  signature: '',
};

export interface Officer {
  role: string;
  duty: string;
  name: string;
  /** 지휘 계통이 아닌 자문 역할이면 점선으로 표시 */
  advisory?: boolean;
}

/** 이사회와 회장의 관계는 칭화교우총회 등록 페이지, 임원 명단은 교우회가 알려준 2027년 기준 */
export const officersAsOf = '2027년';
export const board: Officer = { role: '이사회', duty: '집행 기구', name: '' };
export const president: Officer = { role: '회장', duty: '일상 업무 총괄', name: '박승찬' };
export const officers: Officer[] = [
  { role: '부회장', duty: '', name: '김용경' },
  { role: '고문', duty: '', name: '김동영', advisory: true },
];

/** 사무국. 이름, 전공, 입학년도만 적습니다. 담당 업무(duty)는 정해지면 채웁니다. */
export const secretariat = [
  { name: '이준헌', major: '자동화', entered: 2013, duty: '' },
  { name: '신동휘', major: '일본어', entered: 2010, duty: '' },
  { name: '김순형', major: '법학', entered: 2012, duty: '' },
  { name: '이동혁', major: '신문방송학', entered: 2017, duty: '' },
];

export const contact = {
  email: 'admin@thuaakr.org',
  /** 메일을 받을 수 있게 되면 true로 바꿉니다. 그 전에는 링크 없이 '(생성 중)'을 붙입니다. */
  emailReady: false,
  address: '',
};

/** 참여 페이지의 가입 안내. 비어 있으면 '준비 중'으로 나옵니다. */
export const membership = {
  eligibility: '칭화대학 졸업생과 재학생, 비학위 과정 수료자라면 누구나 가입하실 수 있습니다.',
  grades: [
    { name: '정회원', condition: '동문 인증 후 연회비를 납부한 교우' },
    { name: '준회원', condition: '동문 인증을 마친 교우와 재학생' },
  ],
  documents: [
    { who: '졸업생', document: '졸업증서' },
    { who: '재학생', document: '재학증명서' },
    { who: '비학위 과정 수료자', document: '수료증' },
  ],
  /** 정회원 혜택. 한 항목에 하나씩 적습니다. */
  benefits: [] as string[],
  process: '',
  fee: '',
};

/** 최신 항목을 맨 위에 적습니다. */
export const history = [
  { year: '2026', text: '추융 칭화대 당서기 방한, 한국 교우 대표와 만남', url: 'https://www.tsinghua.edu.cn/info/1177/128018.htm' },
  { year: '2025', text: '제7회 칭화 인사이트 포럼과 칭화인의 밤 개최', url: 'https://www.gametoc.co.kr/news/articleView.html?idxno=104722' },
  { year: '2024', text: '제6회 칭화 인사이트 포럼과 칭화인의 밤 개최', url: 'https://news.nate.com/view/20241110n03459' },
  { year: '2022', text: '한중 수교 30주년 기념 주제로 제5회 칭화포럼 개최', url: 'https://www.tsinghua.org.cn/info/1013/37499.htm' },
  { year: '2022', text: '칭화교우총회 정식 등록', url: 'https://www.tsinghua.org.cn/info/4108/42253.htm' },
  { year: '2019', text: '서울에서 연례 모임 개최, 칭화교우총회 방문단 참석 (당시 연락 가능 교우 700여 명)', url: 'https://www.tsinghua.org.cn/info/1013/23879.htm' },
  { year: '2016', text: '교우 간 지식 공유와 교류를 위한 칭화포럼 시작', url: 'https://v.daum.net/v/20160525000220185' },
  { year: '2007', text: '구빙린 칭화대 총장 방한, 서울에서 한국 교우와 간담', url: 'https://www.tsinghua.org.cn/info/1012/1598.htm' },
  { year: '1999', text: '베이징 한국인 유학생들의 자발적 모임으로 출발', url: 'https://www.tsinghua.org.cn/info/4108/42253.htm' },
];
