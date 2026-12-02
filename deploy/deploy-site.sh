#!/usr/bin/env bash
# deploy-site.sh — переключает сайт на образ ghcr.io/13orisov/site:<SHA>
# Запуск:  sudo deploy-site.sh <SHA коммита, 40 символов>
# Учения:  sudo FORCE_FAIL=1 deploy-site.sh <SHA> — проверка «провалится», скрипт откатится
# Коды выхода: 0 готово · 1 провал и откат · 2 плохой аргумент · 3 идёт другой деплой
#              4 нет образа в реестре · 5 откат тоже не помог
set -euo pipefail

SITE_DIR=/opt/site
IMAGE=ghcr.io/13orisov/site
CHECK_URL=http://127.0.0.1:8080/
LOCK_FILE=/run/lock/deploy-site.lock

log() { logger -t deploy-site -- "$*"; printf '%s\n' "$*"; }

# Замок 3: принимаем только полный SHA коммита и больше ничего
NEW_TAG="${1:-}"
if [[ ! "$NEW_TAG" =~ ^[0-9a-f]{40}$ ]]; then
  log "ОТКАЗ: нужен SHA коммита (40 символов 0-9a-f), получено: '${NEW_TAG:0:80}'"
  exit 2
fi

# Два деплоя одновременно не пускаем
exec 9>"$LOCK_FILE"
if ! flock -n 9; then
  log "ОТКАЗ: уже идёт другой деплой"
  exit 3
fi

cd "$SITE_DIR"
OLD_TAG=$(sed -n 's/^TAG=//p' .env)

if [[ "$NEW_TAG" == "$OLD_TAG" ]]; then
  log "Уже на $NEW_TAG, ничего не делаю"
  exit 0
fi

log "Деплой: $OLD_TAG -> $NEW_TAG"
if ! docker pull --quiet "$IMAGE:$NEW_TAG" >/dev/null; then
  log "ОТКАЗ: образа $IMAGE:$NEW_TAG нет в реестре"
  exit 4
fi

switch_to() {
  printf 'TAG=%s\n' "$1" > .env || return 1
  docker compose up -d --quiet-pull
}

# healthy check — с учётом FORCE_FAIL; при откате вызываем без аргумента
healthy() {
  if [[ "${1:-}" == "check" && "${FORCE_FAIL:-0}" == "1" ]]; then
    log "FORCE_FAIL=1: изображаю проваленную проверку"
    return 1
  fi
  local _
  for _ in {1..10}; do
    if curl -fsS -o /dev/null --max-time 3 "$CHECK_URL"; then
      return 0
    fi
    sleep 2
  done
  return 1
}

# compose up тоже может упасть (контейнер не стартует, порт занят): это провал с откатом,
# а не выход по set -e, после которого сайт лежит, а в .env записан битый TAG
if switch_to "$NEW_TAG" && healthy check; then
  log "ГОТОВО: сайт на $NEW_TAG"
  exit 0
fi

log "ПРОВАЛ: $NEW_TAG не поднялся или не прошёл проверку, откатываюсь на $OLD_TAG"
if switch_to "$OLD_TAG" && healthy; then
  log "ОТКАТ ВЫПОЛНЕН: сайт снова на $OLD_TAG"
  exit 1
fi

log "АВАРИЯ: после отката сайт не отвечает, нужен человек"
exit 5
