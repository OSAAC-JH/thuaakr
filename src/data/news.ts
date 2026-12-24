/**
 * 교우회 공지사항. 최신 공지를 맨 위에 적습니다. 비어 있으면 '등록된 공지사항이 없습니다'로 나옵니다.
 * 이 저장소는 공개되어 있으니 교우의 연락처나 경조사 같은 개인정보는 넣지 마세요.
 */
export interface Notice {
  /** 주소에 쓰는 영문 이름. 한번 공개하면 바꾸지 않습니다. 예: '2027-general-meeting' */
  id: string;
  /** 2027-03-20 */
  date: string;
  title: string;
  /** 목록과 검색 결과에 나오는 한 줄 요약 */
  summary: string;
  /** 본문. 문단마다 한 항목 */
  paragraphs: string[];
  /** 신청서, 관련 기사 등 */
  links?: { label: string; url: string }[];
}
export const notices: Notice[] = [];
