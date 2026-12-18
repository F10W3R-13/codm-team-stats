# 작업 지침 (AGENTS.md)

AI 에이전트가 이 프로젝트에서 따르는 규칙이다. 이 파일이 기준이고 `CLAUDE.md`는 이 파일을 가리킨다.
여기에는 **코드만 봐서는 알 수 없는 것**만 적는다. 구조·페이지 목록·CSS 토큰·지표 공식 같은 세부는 `docs/AGENT_REFERENCE.md`에 있고, 해당 영역을 작업할 때만 읽는다.

## 1. 일하는 방식

- 질문("되나?", "왜?", "어떨지")에는 설명으로만 답하고 코드를 건드리지 않는다. 개선점이 보이면 한두 줄로 제안만 한다. 사용자는 개발자가 아니어서, 시키지 않은 변경이 쌓이면 무엇이 바뀌었는지 따라가기 어렵다.
- 작고 명확한 일(지정된 1~3개 파일, 오타·버그 수정, 이미 "해줘"라고 한 작업)은 묻지 않고 진행한다.
- 다음은 계획을 1~3줄로 말하고 승인받은 뒤 진행한다: 4개 이상 파일 또는 100줄 이상 변경, 새 의존성, 설정·빌드·배포 파일, DB 스키마·마이그레이션. 되돌리기 어렵기 때문이다.
- 로컬에서 검증할 수 없는 변경(배포 후에만 확인되는 것)은 위험을 먼저 알리고 동의를 받는다.
- 요청 범위에서 멈춘다. "이왕 하는 김에" 하는 리팩터는 하지 않는다.
- 답은 한국어로, 결론부터, 필요한 만큼만.

## 2. 검증 — 끝내기 전에 통과해야 하는 것

- 한 번에: `bash scripts/check.sh` (ruff → 루트 pytest → tournament pytest). CI와 Claude 훅이 같은 파일을 실행하므로 이것이 "통과"의 기준이다.
- 루트와 tournament 스위트는 따로 돌린다. 둘이 같은 이름의 최상위 모듈(`db`, `metrics`)을 서로 다른 파일로 임포트해서, 한 프로세스에서 같이 돌리면 양쪽 다 깨진다.
- 테스트는 임시 SQLite와 더미 토큰을 쓴다(`tests/conftest.py`). GPT·Discord 외부 호출이 없으니 마음 놓고 돌려도 된다.
- i18n 키를 추가하면 세 언어(`i18n/_ko.py`·`_en.py`·`_es.py`)에 모두 넣는다. `tests/test_i18n.py`가 키 동일성을 강제한다.
- 클라우드 세션에서는 응답을 끝낼 때 훅(`.claude/hooks/on-stop.sh`)이 check.sh를 돌리고, 실패하면 결과를 되돌려 보내 고치게 한다(3회까지). 검사가 틀렸다고 판단되면 우회하지 말고 무엇이 막는지 말한다.

## 3. 설정으로 잠가 둔 것 (`.claude/settings.json`)

문장으로만 두면 건너뛸 수 있어서 차단 규칙으로 옮겼다.

- `.env`, `service-account.json` 읽기 — 키가 대화나 로그에 남는 것을 막는다.
- `git reset --hard`, `git clean`, `git checkout -- `, `git restore`, `git stash drop`, 강제 푸시 — 커밋 안 된 작업은 되돌릴 수 없다.
- `gh pr merge` — main에 합쳐지면 Railway가 바로 배포한다. 합치는 것은 사용자가 한다.
- `tests/test_metrics.py`, `tests/test_sql_compat.py` 수정 — 지표 공식을 고정하는 테스트다. 공식(`metrics.py`)과 GPT 프롬프트(`prompt.py`)는 출처가 정해져 있어 코치 승인 없이 바꾸지 않는다. 승인받아 공식을 바꿀 때는 사용자가 GitHub에서 `.claude/settings.json`의 해당 두 줄을 지워 잠금을 푼다.
- `scripts/check.sh`, `.claude/hooks/`, `.claude/settings*.json` 수정 — 검사를 고쳐서 통과시키는 것을 막는다.

## 4. Git

- 커밋·푸시는 사용자 허가 후에 한다("커밋·푸시할까요?" 한 줄). 사용자가 이미 "커밋해/푸시해/올려"라고 했으면 바로 진행한다.
- main에 푸시하면 Railway가 자동 배포한다. 푸시는 곧 배포라고 생각한다.
- 커밋하지 않는 것: `.env`, `service-account.json`, `codm.db*`, `*.csv`, `*.bak*`, `*.blueprint*.json`. `.gitignore`에 있지만 `git add -A` 뒤 `git status`로 한 번 더 본다.
- 이 저장소는 누구나 볼 수 있다고 가정하고, 비밀 값·개인 정보·코칭 전사문을 커밋하지 않는다.
- 커밋 메시지는 한국어나 영어 한 줄 제목(필요하면 빈 줄 뒤 본문).

## 5. 실행

- 웹: `uvicorn web_api:app --port 8000` — 이 폴더에서 실행해야 DB·템플릿 경로가 맞는다. Claude 미리보기는 `.claude/launch.json`의 8137 포트를 쓴다.
- 봇: `python bot.py`. 봇+웹 통합(배포용): `python start.py`.
- DB: 환경변수 `DATABASE_URL`이 있으면 Postgres, 없으면 로컬 SQLite(`codm.db`).
- 배포·운영 상세는 `DEPLOYMENT.md`.

## 6. 코드만 봐서는 모르는 것

### DB
- 로컬 `codm.db`와 배포 Postgres는 별개다. 로컬은 금방 낡으니 **데이터 진단은 배포 DB 기준**으로 한다: `railway run --service Postgres python scripts/xxx.py` (`--service web`의 주소는 프라이빗이라 로컬에서 접속할 수 없다). 배포 DB 정리는 admin UI로 한다.
- SQLite에서는 통과하고 Postgres에서만 터지는 것: ① `SELECT DISTINCT ... ORDER BY <표현식>`은 표현식이 SELECT에 있어야 한다 ② `WHERE a=? OR b=? AND c=?`는 `AND`가 먼저 묶이므로 괄호로 묶는다.
- 쿼리는 `?` 자리표시자와 `MAX(0, x)`로 쓰면 `_adapt_sql`이 Postgres용으로 바꾼다.
- DB 파일을 직접 고칠 때는 봇·웹을 먼저 멈추고 백업한다(SQLite 동시 쓰기에 약하다).

### 지표
- HP의 제1 지표는 ZCS, SND의 제1 지표는 RDS다. CTRL은 전용 지표가 없고 K/D 중심이다(코치 승인 후 추가 예정).
- HP 화면에는 K/D와 ZCS를 함께 보이고, SND에는 ZCS를 넣지 않는다(SND에는 OBJ·캡처킬이 없어 의미 없는 값이 된다).
- 공식의 기준은 `metrics.py`다. SQL에도 같은 식이 있고 `tests/test_sql_compat.py`가 둘의 일치를 검사한다. 공식을 문서에 다시 적지 않는다 — 복사본이 낡는다.
- 프롬프트의 지표 정의에 "평균 ~120" 같은 고정 수치를 넣지 않는다. 시즌마다 달라진다(ZCS 평균 s1 116 → s2 68). 기준값은 `queries.metric_baselines()`가 현재 시즌 분포에서 잰다.

### 시즌
- 집계 조회는 기본이 현재 시즌이고 조건은 `_season_cond()` 헬퍼로 통일한다.
- 시즌 필터를 걸면 안 되는 곳: match_id 점조회, admin 전체 목록, `_elapsed_matches`(걸면 시즌 경계에서 경과 수가 리셋된다).
- 다음 시즌 전환 절차는 `docs/AGENT_REFERENCE.md`의 '시즌 아카이빙'.

### AI 인사이트
- 맵 상세의 AI는 "간접적 수치 경향"만 말한다. 직접 전술 지시는 금지다(코치의 영역).
- 웹 인사이트는 평문으로 낸다. 화면이 textContent로 넣어서 마크다운 기호가 그대로 보인다.
- 코칭 지식의 원천은 `coaching brain/knowledge/`(폴더 이름에 공백 있음)다. 로컬은 바로 반영되지만 배포는 git push를 해야 반영된다.

### 우리팀 판별
- 저장 전에 업로더가 디스코드 버튼으로 우리팀을 확정한다. 이름 기반 자동 판별·차단은 넣지 않는다. 용병·닉변 때문에 오판했고, 상대 선수가 로스터에 섞여 힌트를 오염시키는 악순환이 있었다.

### 템플릿·디자인
- Jinja `{{ }}` 안에 JS 연산자(`||`, `&&`)를 쓰면 500이 난다. 분기는 `a if a else b`로.
- 새 요소는 클래스로 쓰고 인라인 `style`은 쓰지 않는다(예외: Jinja 변수로 들어가는 동적 값, 조건부 `display:none`). 색은 `base.html`의 토큰·유틸리티 클래스를 쓴다. 토큰 목록과 디자인 톤은 참고 자료에 있다.

### 언어
- 코치용은 한국어, 선수용은 영어·스페인어다. 디스코드 봇은 영어 고정, 웹은 `?lang=ko|en|es`, 콘솔 로그는 한국어.

### 문서·스킬
- 라우트·함수·템플릿을 지우면 그것을 참조하는 코드와 문서(이 파일, `docs/AGENT_REFERENCE.md`)를 grep해서 같이 고친다. 지운 뒤 문서에 남아 있던 일이 반복됐다.
- OCR 이름 매칭·alias 사전·퍼지 매칭 작업은 `.agents/skills/ocr-alias-matching/SKILL.md`를 읽고 따른다.
