/** 칭화대 가이드의 원문을 마지막으로 확인한 날짜. 내용을 다시 확인하면 고칩니다. */
export const checked = '2026-12-25';

/** 가이드 글 목록. path는 /guide/ 아래의 주소, sections는 목차이며 id는 본문 section의 id와 같아야 합니다. */
export const guides = [
  {
    path: 'study/',
    title: '한국인 유학 가이드',
    summary: '2027학년도 국제학생 학부·대학원 지원 자격, 일정, 제출 서류, 학비, 장학금',
    sections: [
      ['nationality', '국적 요건'],
      ['undergraduate', '학부 지원'],
      ['graduate', '대학원 지원'],
      ['cost', '학비와 생활 비용'],
      ['scholarship', '장학금'],
      ['inquiry', '문의처'],
    ],
  },
  {
    path: 'alumni/',
    title: '졸업생 실무 안내',
    summary: '성적표와 증명서 발급, 졸업·학위증서 분실, 전자 동문카드, 동문 이메일',
    sections: [
      ['certificate', '성적표·증명서 발급'],
      ['lost', '졸업·학위증서 분실'],
      ['card', '전자 동문카드'],
      ['email', '동문 이메일'],
    ],
  },
  {
    path: 'korea/',
    title: '칭화대와 한국',
    summary: '한국 정상급 인사의 방문, 대학 교류, 기업 협력, 한국 유학생과 교우',
    sections: [
      ['visits', '주요 방문'],
      ['universities', '대학 교류'],
      ['industry', '기업 협력'],
      ['alumni', '한국 유학생과 교우'],
    ],
  },
];
