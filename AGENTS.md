# 작업 지침

칭화대학 한국교우회(韩国清华校友会, THUAAKR) 공식 홈페이지 저장소. Astro 정적 사이트이며 답변과 문서는 한국어로 작성합니다.

작업 전 [docs/handoff.md](docs/handoff.md)에서 진행 상황을 확인하고, 작업을 마치면 갱신합니다.

## 문서

| 문서 | 내용 |
|---|---|
| [docs/handoff.md](docs/handoff.md) | 진행 상황, 결정 사항, 남은 일 |
| [docs/checklist.md](docs/checklist.md) | 사용자와 교우회가 확인할 항목. 새 항목이 생기거나 답을 받으면 갱신 |
| [docs/outline.md](docs/outline.md) | 메뉴, 디자인, 문구 원칙 |
| [docs/design-guide.md](docs/design-guide.md) | 화면별 UI/UX 판단 기준과 검증 항목. 색상·글꼴 견본은 `resources/design-guide.html` |
| [docs/sitemap.md](docs/sitemap.md) | 세부 메뉴와 단계, 모교소식 피드 연결 |
| [docs/geo.md](docs/geo.md) | AI 검색 노출 방침, 공식 명칭 |
| [docs/content-db.md](docs/content-db.md) | 콘텐츠 DB 설계 초안. 표 정의는 `db/content.sql` |
| [docs/api.md](docs/api.md) | AI 비서 연동 API 규칙 초안 (3단계) |
| [docs/agent-post.md](docs/agent-post.md) | 에이전트 글 등록·검수 게시 설계 초안 |
| [docs/signup.md](docs/signup.md) | 가입 절차, 중복 가입 방지, 게시 규칙 초안 (3단계) |
| [docs/member-db.md](docs/member-db.md) | 회원 DB, 암호화, 관리 권한, 파기 설계 초안. 표 정의는 `db/members.sql` |
| [docs/security.md](docs/security.md) | 보안·개인정보 점검 항목, 호스팅·도메인 검토 |
| [docs/tech.md](docs/tech.md) | 기술 선택, 지원 환경, 호스팅 이전 |
| [resources/README.md](resources/README.md) | 색상·로고 출처와 사용 조건 |

## 작업 순서

1. `git pull --ff-only`로 최신 상태를 받습니다. 사용자가 GitHub에 직접 자료를 올리기도 합니다.
2. 메뉴는 한 번에 하나씩 만듭니다.
3. `npm run build`에서 오류와 경고가 없는지 확인합니다.
4. 360px과 1280px 화면에서 가로 넘침, 줄바꿈, 메뉴 동작, 링크를 확인합니다.
5. 커밋한 뒤 사용자에게 화면을 보여 주고, **승인을 받은 다음 푸시합니다.** `main`에 푸시하면 공개 시험판에 바로 배포됩니다.
6. 배포가 끝나면 실제 주소에서 반영 여부를 확인합니다.

## 실행

- Node.js 22.23.4 이상
- OneDrive 폴더에서는 `npm install`이 매우 느립니다. 폴더 밖에 복사하거나 복제해서 설치·빌드합니다.
- 명령: `npm install`, `npm run dev`, `npm run build`, `npm run preview`
- 내부 링크는 `import.meta.env.BASE_URL`을 기준으로 만듭니다. 시험판 주소에 `/thuaakr`가 붙기 때문입니다.
- 외부 링크만 새 탭에서 엽니다(`target="_blank" rel="noopener"` 또는 `Ext.astro`). 로고, 메뉴 등 사이트 내부 링크는 같은 탭에서 엽니다. 외부 링크 앞의 아이콘은 `global.css`에서 자동으로 붙습니다.

## 파일 위치

- 공통 틀: `src/layouts/Base.astro`, `src/components/`
- 페이지: `src/pages/`
- 메뉴: `src/data/menu.ts`(상단 메뉴와 홈의 사이트맵)
- 내용: `src/data/about.ts`(소개·임원·사무국·연혁), `src/data/events.ts`(행사), `src/data/news.ts`(공지사항), `src/data/alumni.ts`(동문 소식), `src/data/agent-posts.ts`(에이전트 글 읽기), `src/data/thumbnail.ts`(갤러리 썸네일 수집), `src/data/guide.ts`(가이드 목록·확인 날짜), `src/data/feed.json`(모교소식)
- 스타일: `src/styles/global.css`, `resources/tokens.css`
- 배포: `.github/workflows/pages.yml`

## 문구

- 번역투를 쓰지 않습니다. 안내문은 간결한 존댓말, 제목·목록·연혁·요약은 명사형으로 씁니다.
  - "교우를 잇습니다" → "교우 간 친목"
  - "이름이 여러 가지인가요?" → "행사 명칭 안내"
- "검토용 시험판", "확인 중" 같은 제작 과정의 문구는 화면에 넣지 않고 `docs/handoff.md`에 적습니다. 비어 있는 항목의 "준비 중"은 사용합니다.
- 연혁과 행사는 최신순으로 배열합니다.
- 사실과 수치는 원문을 확인하고 출처를 답니다. 확인되지 않은 내용을 지어내지 않습니다.

## 디자인

- UI/UX 작업은 [화면 설계와 검토](docs/design-guide.md)를 참고합니다.
- 색상과 간격은 `resources/tokens.css`의 변수를 사용합니다.
- 카드 나열, 그라데이션, 이모지, 과한 애니메이션을 쓰지 않습니다. 동문 소식의 사업·성과, 강연·콘텐츠 갤러리만 예외입니다.
- 로고의 모양과 색을 바꾸지 않습니다.

## 개인정보

이 저장소와 시험판은 누구나 볼 수 있고, 한번 푸시한 내용은 지워도 기록에 남습니다.

- 교우 명단, 생년월일, 개인 이메일, 전화번호, 비밀번호, API 키를 올리지 않습니다. 커밋 메시지와 문서도 같습니다.
- 임원과 사무국은 본인이 공개에 동의한 정보만 올립니다. 사무국은 이름, 전공, 입학년도, 담당만 적습니다.
