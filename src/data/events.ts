/** 예정 행사. 비어 있으면 화면에 '예정된 행사가 없습니다'로 나옵니다. */
export interface UpcomingEvent {
  /** 2027-03-20 */
  date: string;
  title: string;
  place: string;
  note?: string;
  /** 행사 안내 페이지 주소 */
  url?: string;
  /** 참가 신청 페이지 주소. 적으면 '참가 신청' 링크를 표시합니다. */
  apply?: string;
}
export const upcoming: UpcomingEvent[] = [];

/** 지난 행사. date는 확인된 만큼만 적습니다 (2022-08-03 또는 2016-02). */
export interface PastEvent {
  date: string;
  title: string;
  /** 칭화포럼 회차 */
  forum?: number;
  topic?: string;
  place?: string;
  note: string;
  source: { name: string; url: string; lang?: '중국어' };
}
export const past: PastEvent[] = [
  {
    date: '2025-12-03',
    title: '제7회 칭화 인사이트 포럼',
    forum: 7,
    topic: '한중 관계 협력 강화를 위한 방안과 과제',
    place: '서울 프레지던트호텔',
    note: '신정승 전 주중대사의 기조 발제에 이어 외교·경제·법률 전문가 좌담 진행. 교우와 전문가 80여 명 참석, ‘칭화인의 밤’ 동시 개최',
    source: { name: '게임톡', url: 'https://www.gametoc.co.kr/news/articleView.html?idxno=104722' },
  },
  {
    date: '2024-11-08',
    title: '제6회 칭화 인사이트 포럼',
    forum: 6,
    topic: '글로벌 지정학적 위기와 한중 외교·경제 협력 방향',
    place: '서울 프레지던트호텔',
    note: '교우와 재학생 등 100여 명 참석. 주한중국대사관·중국남방항공 후원, ‘칭화인의 밤’ 동시 개최',
    source: { name: '아시아투데이', url: 'https://news.nate.com/view/20241110n03459' },
  },
  {
    date: '2022-08-03',
    title: '제5회 칭화포럼',
    forum: 5,
    topic: '한중 수교 30주년, 미래 협력을 위한 준비와 과제',
    place: '서울 리베라호텔',
    note: '교우와 전문가 약 100명 참석. 포럼 종료 후 ‘칭화인의 밤’ 개최',
    source: { name: '칭화교우총회', url: 'https://www.tsinghua.org.cn/info/1013/37499.htm', lang: '중국어' },
  },
  {
    date: '2019-12-07',
    title: '2019년 한국교우회 연례 모임',
    place: '서울',
    note: '칭화교우총회 방문단과 한국 교우 30여 명 참석',
    source: { name: '칭화교우총회', url: 'https://www.tsinghua.org.cn/info/1013/23879.htm', lang: '중국어' },
  },
  {
    date: '2019-06-20',
    title: '제4회 칭화 차이나 인사이트 포럼',
    forum: 4,
    topic: '신중국 설립 70주년과 새로운 한중 관계',
    place: '주한중국대사관',
    note: '교우 전문가, 한중 기업인, 대사관 관계자 등 100여 명 참석',
    source: { name: '아주경제', url: 'https://www.ajunews.com/view/20190624144937180' },
  },
  {
    date: '2016-05',
    title: '제2회 칭화 차이나 인사이트 포럼',
    forum: 2,
    note: '5월 28일 개최 예정으로 보도',
    source: { name: '중앙일보', url: 'https://v.daum.net/v/20160525000220185' },
  },
  {
    date: '2016-02',
    title: '제1회 칭화 차이나 인사이트 포럼',
    forum: 1,
    note: '교우 간 지식 공유와 교류를 위해 첫 회 개최',
    source: { name: '중앙일보', url: 'https://v.daum.net/v/20160525000220185' },
  },
];
export const forums = past.filter((e) => e.forum);

export const dot = (date: string) => date.replaceAll('-', '.');
