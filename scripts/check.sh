#!/usr/bin/env bash
# 이 레포의 "통과" 기준은 이 파일 하나다.
# CI(.github/workflows/ci.yml)와 Claude 훅(.claude/hooks/on-stop.sh)이 똑같이 이 파일을 실행한다.
# 새로 받은(fresh clone) 우분투에서도 돌도록, 의존성이 없으면 .venv를 만들어 설치한다.
set -u
cd "$(dirname "$0")/.." || exit 1

PY="${PYTHON:-}"
if [ -z "$PY" ]; then
  if   [ -x .venv/bin/python ];         then PY=.venv/bin/python
  elif [ -x .venv/Scripts/python.exe ]; then PY=.venv/Scripts/python.exe
  elif command -v python >/dev/null 2>&1; then PY=python
  else PY=python3
  fi
fi

if ! "$PY" -c "import fastapi, httpx, pytest" >/dev/null 2>&1 || ! "$PY" -m ruff --version >/dev/null 2>&1; then
  echo "== 의존성이 없어 .venv에 설치한다"
  python3 -m venv .venv || { echo "venv 생성 실패"; exit 1; }
  PY=.venv/bin/python
  "$PY" -m pip install -q -r requirements.txt httpx ruff || { echo "의존성 설치 실패"; exit 1; }
fi

fail=0
step() { echo "== $*"; "$@" || fail=1; }

step "$PY" -m ruff check .
step "$PY" -m pytest -q
# tournament 스위트는 반드시 별도 프로세스 — 루트와 같은 이름의 최상위 모듈(db, metrics)을
# 다른 파일로 임포트해서 한 프로세스에서 같이 돌리면 양쪽 다 깨진다 (pytest.ini 참조).
step "$PY" -m pytest tournament/tests -q

if [ "$fail" -ne 0 ]; then echo "CHECK FAILED"; exit 1; fi
echo "CHECK OK"
