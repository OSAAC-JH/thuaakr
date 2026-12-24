/**
 * 교우회 소개 페이지의 내용입니다. 값이 비어 있으면 화면에 '준비 중'으로 나옵니다.
 * 이 저장소는 공개되어 있으니, 본인이 공개에 동의한 이름과 연락처만 넣으세요.
 */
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

export const contact = {
  email: '',
  address: '',
};

export const history = [
  { year: '1999', text: '베이징의 한국인 유학생들이 자발적으로 모임을 시작', url: 'https://www.tsinghua.org.cn/info/4108/42253.htm' },
  { year: '2016', text: '교우가 지식을 나누고 교류하는 칭화포럼을 시작', url: 'https://v.daum.net/v/20160525000220185' },
  { year: '2019', text: '서울에서 연례 모임 개최, 칭화교우총회 방문단 참석. 당시 연락이 닿는 교우 700여 명', url: 'https://www.tsinghua.org.cn/info/1013/23879.htm' },
  { year: '2022', text: '칭화교우총회에 정식 등록', url: 'https://www.tsinghua.org.cn/info/4108/42253.htm' },
  { year: '2022', text: '한중 수교 30주년을 주제로 제5회 칭화포럼 개최', url: 'https://www.tsinghua.org.cn/info/1013/37499.htm' },
  { year: '2025', text: '제7회 칭화 인사이트 포럼과 칭화인의 밤 개최', url: 'https://www.gametoc.co.kr/news/articleView.html?idxno=104722' },
  { year: '2026', text: '방한한 추융 칭화대 당서기가 한국 교우 대표와 만남', url: 'https://www.tsinghua.edu.cn/info/1177/128018.htm' },
];
