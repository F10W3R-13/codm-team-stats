#!/bin/bash
# Claude가 응답을 끝내려 할 때 실행된다.
# 종료 코드 0 = 통과(끝냄) / 2 = 실패(아래 stderr가 Claude에게 돌아가 이어서 고침) / 그 외 = 훅 자체 고장.
# 클라우드 세션에서만 검사한다 — 로컬 PC(Windows)는 파이썬 경로가 제각각이라 여기서 강제하지 않고,
# 로컬에서는 AGENTS.md의 `bash scripts/check.sh`를 직접 돌린다.
[ "$CLAUDE_CODE_REMOTE" = "true" ] || exit 0
cd "$CLAUDE_PROJECT_DIR" || exit 2

LOG=/tmp/codm-check.log
TRIES=/tmp/codm-check.tries

if bash scripts/check.sh > "$LOG" 2>&1 < /dev/null; then
  rm -f "$TRIES"; echo "Checks passed"; exit 0
fi

# 절대 통과할 수 없는 검사 때문에 세션이 끝없이 도는 것을 막는다: 3번까지만 되돌려 보낸다.
echo try >> "$TRIES"
if [ "$(wc -l < "$TRIES")" -gt 3 ]; then
  rm -f "$TRIES"
  echo '{"systemMessage": "scripts/check.sh가 세 번 고쳐도 계속 실패합니다. 합치기 전에 직접 확인이 필요합니다."}'
  exit 0
fi

echo "scripts/check.sh 실패:" >&2
tail -n 80 "$LOG" | tail -c 8000 >&2
echo "검사가 틀렸거나 접근할 수 없는 것이 있으면 우회하지 말고, 무엇이 막고 있는지 말할 것." >&2
echo "Checks failed"
exit 2
