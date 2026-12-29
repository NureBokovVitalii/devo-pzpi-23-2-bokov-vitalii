# Спільні функції скриптів розгортання
cd "$(dirname "${BASH_SOURCE[0]}")"
touch state.env

dc() { docker compose --env-file state.env "$@"; }
log() { printf '%s %s\n' "$(date +%T)" "$*"; }

active_color() { cat active 2>/dev/null || echo none; }
other_color() { [ "$1" = blue ] && echo green || echo blue; }

# set_var NAME VALUE – записати змінну у state.env
set_var() {
  grep -v "^$1=" state.env > state.tmp || true
  echo "$1=$2" >> state.tmp
  mv state.tmp state.env
}

# wait_ready COLOR – три успішні readiness-перевірки поспіль, до 30 спроб
wait_ready() {
  local ok=0
  for _ in $(seq 30); do
    if dc exec -T edge wget -q -T 3 -O /dev/null "http://app-$1:8080/health/ready"; then ok=$((ok + 1)); else ok=0; fi
    [ "$ok" -ge 3 ] && return 0
    sleep 1
  done
  return 1
}

# smoke COLOR – ключові сторінки нового кольору відповідають 200 ще до перемикання
smoke() {
  local path
  for path in ${SMOKE_PATHS:-/ /catalog}; do
    dc exec -T edge wget -q -T 5 -O /dev/null "http://app-$1:8080$path" || { log "smoke: $path не відповідає 200"; return 1; }
  done
}

# switch_to COLOR – атомарна заміна upstream і плавне перезавантаження Nginx
switch_to() {
  local old; old=$(cat nginx/active.upstream)
  echo "server app-$1:8080;" > nginx/active.upstream
  if ! dc exec -T edge nginx -t -q; then
    echo "$old" > nginx/active.upstream
    return 1
  fi
  dc exec -T edge nginx -s reload
  echo "$1" > active
}
