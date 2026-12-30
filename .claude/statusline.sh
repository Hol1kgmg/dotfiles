#!/bin/bash
# 標準入力からJSON形式のデータを読み込む
input=$(cat)

# 各種情報を取得
model=$(echo "$input" | jq -r '.model.display_name // "Claude"')
used=$(echo "$input" | jq -r '.context_window.used_percentage // "0"')
duration_ms=$(echo "$input" | jq -r '.cost.total_api_duration_ms // "0"')

transcript=$(echo "$input" | jq -r '.transcript_path // empty')

api_sec=$((${duration_ms%.*} / 1000))
api_time="$((api_sec % 60))s"
[ "$api_sec" -ge 60 ] && api_time="$((api_sec / 60 % 60))m${api_time}"
[ "$api_sec" -ge 3600 ] && api_time="$((api_sec / 3600))h${api_time}"

last_active=$(grep '"type":"assistant"' "$transcript" 2>/dev/null | tail -n 1 | TZ=Asia/Tokyo jq -r '.timestamp[:19] + "Z" | fromdate | strflocaltime("%T")')

# gh は API を叩いて 0.5 秒ほどかかるため、リポジトリとブランチごとに 5 分キャッシュする
pr_cache="${TMPDIR:-/tmp}/statusline-pr$(git rev-parse --show-toplevel 2>/dev/null | tr / _)-$(git branch --show-current 2>/dev/null | tr / _)"
if [ -z "$(find "$pr_cache" -mmin -5 2>/dev/null)" ]; then
  gh pr view --json number -q '" | PR#\(.number)"' > "$pr_cache" 2>/dev/null
fi
pr=$(cat "$pr_cache")

used_int=${used%.*}
if [ "$used_int" -ge 60 ]; then
  color=31
elif [ "$used_int" -ge 40 ]; then
  color=33
else
  color=0
fi

# ステータスライン表示
printf '%s (%s) | Context: \033[%sm%s%%\033[0m | %s%s\n' "$model" "$api_time" "$color" "$used" "${last_active:--}" "$pr"
