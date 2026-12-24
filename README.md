# 칭화대학 한국교우회 홈페이지

Astro + TypeScript + 일반 CSS로 만듭니다.

시험판: https://osaac-jh.github.io/thuaakr/ (`main`에 올리면 자동으로 갱신)

이 저장소는 공개되어 있습니다. 교우 명단, 연락처, 비밀번호, API 키는 올리지 마세요.

- 작업 지침: [AGENTS.md](AGENTS.md)
- 진행 상황과 남은 일: [docs/handoff.md](docs/handoff.md)
- 기획안(메뉴·디자인·문구 원칙): [docs/outline.md](docs/outline.md)
- 사이트맵: [docs/sitemap.md](docs/sitemap.md)
- 디자인 가이드와 로고: [resources](resources/README.md)
- AI 검색 노출(GEO) 방침: [docs/geo.md](docs/geo.md)
- 제작 기술: [docs/tech.md](docs/tech.md)

## 실행

Node.js 22.23.4 이상이 필요합니다. **OneDrive 밖의 폴더에 저장소를 복제해서 실행하세요.** OneDrive 안에서는 수만 개의 파일이 함께 동기화되어 설치가 매우 느립니다.

```
npm install
npm run dev
```

`npm run build`는 코드를 검사하고 `dist/`에 배포용 파일을 만듭니다. 하위 주소에 올릴 때는 `SITE_URL`과 `BASE_PATH` 환경 변수를 지정합니다.

## 내용 고치기

- 모교소식: `src/data/feed.json`. 수집 에이전트의 JSON과 필드가 같으며, 지금은 원문을 확인한 5건만 있습니다.
- 홈 화면 문구: `src/pages/index.astro`
- 행사(예정, 지난 행사, 칭화포럼): `src/data/events.ts`
- 교우회 소개(인사말, 연혁, 임원, 사무국, 연락처): `src/data/about.ts`. 비어 있는 값은 화면에 '준비 중'으로 나옵니다.

## Claude Code 플러그인

`.claude/settings.json`에 이 프로젝트용으로 지정했습니다.

| 플러그인 | 용도 |
|---|---|
| [Unslop](https://github.com/heydamir/unslop) (Damir Sokolovsky, CC BY 4.0) | 화면의 AI 티를 점검하고 고침. `/unslop` |
| [Modern Web Guidance](https://github.com/googlechrome/modern-web-guidance) (Google Chrome) | 최신 웹 표준 지침 조회 |

## 정식 공개 전에 할 일

[docs/handoff.md](docs/handoff.md)에서 관리합니다.
