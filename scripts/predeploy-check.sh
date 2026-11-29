#!/usr/bin/env bash
# Проверка перед выкладкой на сервер: локальная копия должна совпадать с GitHub.
# Владелец работает с ПК и с ноутбука — на GitHub могут быть правки с другой машины.
# Использование: bash scripts/predeploy-check.sh [ветка]   (по умолчанию main)
set -euo pipefail

BRANCH="${1:-main}"
cd "$(git rev-parse --show-toplevel)"

git fetch --quiet origin
fail=0

current="$(git rev-parse --abbrev-ref HEAD)"
if [ "$current" != "$BRANCH" ]; then
  echo "✗ Текущая ветка '$current', выкладывается только '$BRANCH'."
  fail=1
fi

if [ -n "$(git status --porcelain)" ]; then
  echo "✗ Есть незакоммиченные изменения:"
  git status --short
  fail=1
fi

behind="$(git rev-list --count "HEAD..origin/$BRANCH")"
ahead="$(git rev-list --count "origin/$BRANCH..HEAD")"

if [ "$behind" -gt 0 ]; then
  echo "✗ На GitHub $behind коммит(ов), которых нет здесь (другая машина или другие участники):"
  git log --oneline "HEAD..origin/$BRANCH"
  echo "  → git pull --rebase origin $BRANCH, пересобрать и проверить."
  fail=1
fi

if [ "$ahead" -gt 0 ]; then
  echo "✗ $ahead локальный(х) коммит(ов) не отправлены на GitHub:"
  git log --oneline "origin/$BRANCH..HEAD"
  echo "  → git push, чтобы другая машина знала, что выкладывается."
  fail=1
fi

if [ "$fail" -ne 0 ]; then
  echo
  echo "Выкладка ОСТАНОВЛЕНА. Исправьте пункты выше и запустите проверку снова."
  exit 1
fi

echo "✓ Локальная копия совпадает с origin/$BRANCH ($(git rev-parse --short HEAD)). Можно выкладывать."
