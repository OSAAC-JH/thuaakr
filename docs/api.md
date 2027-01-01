# AI 비서 연동 규칙

상태: 초안 (2026-12-26). 구현 전이며, 로그인·동문 인증·DB를 도입하는 3단계에서 적용합니다. 그 전에 소수의 교우로 시작하는 방식은 [agent-post.md](agent-post.md)에 있습니다.

교우가 자신의 AI 비서에게 주소를 전달하면, 비서가 썸네일과 내용을 정리해 동문 소식 초안을 만드는 방식입니다.

## 원칙

1. **특정 제품에 묶이지 않음.** HTTP API를 기준으로 하고, 같은 기능을 MCP 서버로도 제공
2. **비서는 교우 본인의 권한만 사용.** 비밀번호를 받지 않고, 본인이 승인한 범위에서만 동작
3. **비서는 초안까지만.** 분류와 관계없이 교우 본인이 확인하고 공개에 동의해야 게시. 사무국 검수는 없음 (2026-12-26 결정)
4. **이미지는 비서가 가져옴.** 우리 서버는 소셜미디어에 접속하지 않고, 받은 파일만 검사해 저장
5. **비서 없이도 같은 일을 할 수 있음.** 홈페이지 등록 화면도 같은 API 사용

## 흐름

1. 교우가 홈페이지에 로그인해 AI 비서 연결을 승인
2. 비서에게 "이 영상을 동문 소식에 올려 줘"라고 주소 전달
3. 비서가 썸네일과 제목, 요약을 정리해 이미지와 초안 전송 (인바운드)
4. 교우가 홈페이지에서 미리보기를 확인하고 공개에 동의하면 바로 게시
5. 게시 결과를 비서에 전달 (아웃바운드)

| 상태 | 의미 | 다음 단계로 넘기는 사람 |
|---|---|---|
| `draft` | 비서가 보낸 초안 | 교우 본인 |
| `published` | 게시 중 | - |
| `removed` | 사무국이 내림. 사유 포함 | 교우가 고쳐 다시 게시 |
| `withdrawn` | 본인이 내림 | - |
| `expired` | 마감일 또는 보관 기간 경과 | - |

`draft`나 `removed`에서 `published`로 바꾸는 API는 비서에 제공하지 않습니다. 공개 동의는 본인이 홈페이지에서 직접 합니다.

## 인증

- OAuth 2.1 인가 코드 방식과 PKCE 사용. 교우마다, 비서마다 따로 승인
- 접근 토큰은 1시간. 갱신 토큰은 쓸 때마다 교체하고, 홈페이지에서 언제든 연결 해제
- 동문 인증을 마친 정회원과 준회원만 연결 가능
- 토큰을 주소(URL)에 넣지 않음
- 토큰은 해시 값만 저장하고, 회원이 정지되거나 탈퇴하면 연결도 바로 해제. 회원 화면을 별도 주소로 분리하면 아래 예시의 `thuaakr.org/my/`도 함께 변경 ([member-db.md](member-db.md))

| 권한 | 허용하는 일 |
|---|---|
| `posts:read` | 본인 글의 내용과 상태 조회 |
| `posts:write` | 초안 작성·수정, 본인 글 내리기 |
| `media:write` | 이미지 올리기 |
| `events:read` | 처리 결과 알림 받기 |

교우 명단, 다른 교우의 연락처, 회비 정보는 어떤 권한으로도 제공하지 않습니다.

## 인바운드: 비서 → 홈페이지

기본 주소는 `https://api.thuaakr.org/v1`(예정)입니다. JSON과 UTF-8을 사용하고, 날짜는 시간대를 포함한 ISO 8601로 적습니다.

| 요청 | 기능 | MCP 도구 이름 |
|---|---|---|
| `GET /categories` | 분류별 필수 항목과 게재 기준 조회 | `get_posting_rules` |
| `POST /media` | 이미지 올리기용 일회용 주소 발급 (10분 유효) | `create_image_upload` |
| `POST /posts` | 초안 작성 | `create_draft` |
| `PATCH /posts/{id}` | 초안 또는 사무국이 내린 글 수정 | `update_draft` |
| `GET /posts`, `GET /posts/{id}` | 본인 글 목록과 상태 조회 | `list_my_posts`, `get_my_post` |
| `POST /posts/{id}/withdraw` | 본인 글 내리기 | `withdraw_post` |

### 초안 예시

```http
POST /v1/posts
Authorization: Bearer <접근 토큰>
Idempotency-Key: <요청마다 고유한 값>
Content-Type: application/json

{
  "category": "content",
  "title": "○○○ 교우의 중국 경제 강연",
  "summary": "중국 소비 시장의 변화를 다룬 강연",
  "links": [{ "label": "유튜브 영상", "url": "https://www.youtube.com/watch?v=..." }],
  "image_id": "img_123",
  "image_source": "https://www.youtube.com/watch?v=..."
}
```

```json
{
  "id": "post_123",
  "status": "draft",
  "review_url": "https://thuaakr.org/my/posts/post_123"
}
```

비서는 `review_url`을 교우에게 전달합니다. 이미지를 보내지 못하는 비서도 초안은 만들 수 있고, 사진은 교우가 이 화면에서 추가합니다.

### 분류별 항목

`src/data/alumni.ts`의 구조를 따릅니다.

| 분류 | `category` | 추가 필수 항목 |
|---|---|---|
| 경조사 | `family` | `ceremony.type`(예식·발인), `ceremony.at` |
| 채용공고 | `jobs` | `employment`(정규직·계약직·인턴). `deadline`은 선택 |
| 사업·성과 | `activity` | 없음. 이미지 선택 |
| 강연·콘텐츠 | `content` | `links` 1개 이상. 이미지 선택 |
| 기고문 | `columns` | `paragraphs` |

### 이미지

- JPEG, PNG, WebP. 5MB 이하, 가로 400px 이상 권장
- 서버에서 형식을 다시 확인하고 WebP로 변환. 위치 등 사진 정보는 삭제
- 본인의 게시물이거나 사용 허락을 받은 이미지만 허용

### 제한과 오류

- 교우 한 명당 하루 초안 20건, 이미지 40장. 초과하면 `429`와 `Retry-After`
- 같은 `Idempotency-Key`로 다시 보내면 새 글을 만들지 않고 처음 결과를 반환
- 오류는 RFC 9457 형식으로, 비서가 고칠 항목을 함께 안내

```json
{
  "type": "https://thuaakr.org/problems/validation",
  "title": "필수 항목 누락",
  "status": 422,
  "errors": [{ "field": "ceremony.at", "message": "예식 또는 발인 일시를 입력해 주시기 바랍니다." }]
}
```

## 아웃바운드: 홈페이지 → 비서

| 이벤트 | 시점 |
|---|---|
| `post.published` | 게시 완료. 공개 주소 포함 |
| `post.removed` | 사무국이 내림. 사유 포함 |
| `post.expiring` | 채용공고 마감 3일 전 |
| `post.expired` | 기한이 지나 내려감 |

- 기본은 비서가 `GET /events?after=<마지막 이벤트 id>`로 조회. MCP 도구 이름은 `list_updates`
- 수신 주소가 있는 서비스에는 웹훅 제공. HTTPS만 허용하고 내부망 주소는 차단
- 웹훅에는 시각과 HMAC-SHA256 서명을 붙이고, 5분이 지난 요청은 받는 쪽에서 거부하도록 안내
- 실패하면 24시간 동안 간격을 늘려 다시 전송. 같은 이벤트가 두 번 갈 수 있으므로 이벤트 `id`로 중복 확인
- 내용은 글 번호, 상태, 공개 주소, 내린 사유로 한정. 이름과 경조사 내용은 넣지 않음

```json
{
  "id": "evt_123",
  "type": "post.published",
  "created_at": "2027-03-20T13:00:00+09:00",
  "data": { "post_id": "post_123", "url": "https://thuaakr.org/news/alumni/content/post_123/" }
}
```

공개된 동문 소식을 새 글 알림용 피드(JSON Feed)로 제공하는 방안은 따로 검토합니다. 경조사는 제외합니다.

## 안전

- 제목, 요약, 주소는 모두 일반 글자로만 처리. HTML과 스크립트는 허용하지 않음
- 신고된 글을 살펴볼 때 AI를 쓰더라도 글 안의 지시문을 따르지 않게 하고, 글을 내리는 결정은 사람이 함
- 전화번호, 계좌번호, 개인 이메일로 보이는 내용은 게시 전에 경고
- 부고는 유족의 동의 여부를 본인 확인 화면에서 따로 확인
- 접속 기록에는 교우, 비서, 요청, 시각만 남기고 본문과 토큰은 남기지 않음
- 호환되지 않는 변경은 `/v2`로 분리하고 기존 버전은 6개월 유지

## 서비스별 연결 가능성 (2026-12-26 확인)

| 서비스 | 확인한 내용 | 방침 |
|---|---|---|
| 뮤즈(Meta Muse) | 공개 HTTPS 주소의 MCP 서버를 사용자 커넥터로 연결 가능하다는 안내 다수. 공식 목록에 올리려면 심사 필요. 메타 공식 문서는 아직 확인하지 못함 | MCP 서버로 연결 |
| 피클(Pickle) | 공식 API와 커넥터 문서를 찾지 못함. 공개된 연동 도구는 비공식 | 공식 연동 수단이 나오면 연결. 비공식 도구는 사용하지 않음 |
| 그 밖의 비서 | MCP 또는 HTTP API를 지원하면 연결 가능 | 같은 규칙 적용 |

이미지를 가져와 외부로 보낼 수 있는지는 비서마다 달라, 구현 전에 실제로 시험해야 합니다.

## 필요한 준비

- 도메인, 호스팅, 로그인과 동문 인증, DB, 이미지 저장소
- 개인정보처리방침. AI 비서 회사로 전달되는 정보와 국외 이전 여부 포함
- 게시 내용을 공개 GitHub 저장소가 아닌 DB에 저장. 삭제한 글이 기록에 남는 문제도 함께 해결
- 회원 가입과 글 신고·관리 화면 ([signup.md](signup.md))

## 정할 사항

정회원과 준회원의 권한 차이, 하루 등록 한도는 [checklist.md](checklist.md)의 B5, B10에서 관리합니다.

## 근거

- [MCP 인증 규격 (2026-07-28)](https://modelcontextprotocol.io/specification/2026-07-28/basic/authorization): 보호 자원 메타데이터(RFC 9728) 필수, 클라이언트 ID 메타데이터 문서 사용. 동적 클라이언트 등록은 이전 방식과의 호환용
- [뮤즈의 MCP 연결 안내](https://dev.to/balaji_seenivasan_654eac4/meta-muse-vs-meta-ai-how-to-connect-an-mcp-server-1dap), [커넥터 안내](https://shipwithmuse.live/blog/muse-connectors-guide) (제3자 작성)
- [피클 비공식 도구의 설명](https://github.com/puyokura/pickle-cli) (제3자 작성)
