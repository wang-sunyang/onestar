#!/usr/bin/env bash
# PR 体积提醒：默认只提醒，不阻断（退出码恒为 0）。
#
# 用法：
#   scripts/pr-size-check.sh            # 提醒模式，比对 origin/main...HEAD
#   scripts/pr-size-check.sh --strict   # 超阈值时退出码 1（默认不启用）
#   BASE_REF=origin/main scripts/pr-size-check.sh
#
# 退出码：
#   0  未超阈值，或提醒模式下的超阈值
#   1  --strict 且超阈值
#   2  用法错误 / 不在 git 仓库内
#
# 本地验证命令：
#   scripts/pr-size-check.sh ; echo $?        # 期望 0
#   scripts/pr-size-check.sh --strict ; echo $?  # 小改动时也应为 0

set -uo pipefail

STRICT=0
[ "${1:-}" = "--strict" ] && STRICT=1

MAX_LINES="${MAX_LINES:-400}"
MAX_FILES="${MAX_FILES:-10}"
BASE_REF="${BASE_REF:-origin/main}"

git rev-parse --git-dir >/dev/null 2>&1 || { echo "不在 git 仓库内" >&2; exit 2; }
if ! git rev-parse --verify -q "$BASE_REF" >/dev/null 2>&1; then
  echo "[INFO] 找不到基线 $BASE_REF（本地可先 git fetch origin main）"
  echo "[INFO] 无法统计，按通过处理"
  exit 0
fi

# 排除项：二进制资源、截图、构建产物、锁文件、生成物
EXCLUDES='^(assets/|res/drawable|res/mipmap|docs/screenshots/|build/|ci-keys/|.*\.(png|jpg|jpeg|webp|gif|ico|jar|so|keystore)$|.*lock.*$)'

mapfile -t FILES < <(git diff --name-only "$BASE_REF"...HEAD 2>/dev/null | grep -Ev "$EXCLUDES" || true)
FILE_COUNT="${#FILES[@]}"

LINES=0
if [ "$FILE_COUNT" -gt 0 ]; then
  LINES="$(git diff --numstat "$BASE_REF"...HEAD 2>/dev/null \
    | grep -Ev "$EXCLUDES" \
    | awk '{a=$1; d=$2; if (a ~ /^[0-9]+$/) s+=a; if (d ~ /^[0-9]+$/) s+=d} END {print s+0}')"
fi

echo "有效变更：${LINES} 行 / ${FILE_COUNT} 个文件（排除资源、截图、构建产物与锁文件）"
echo "软阈值：${MAX_LINES} 行 / ${MAX_FILES} 个文件（见 docs/engineering/change-policy.md 第三节）"

OVER=0
if [ "$LINES" -gt "$MAX_LINES" ]; then echo "[WARN] 变更行数超过软阈值"; OVER=1; fi
if [ "$FILE_COUNT" -gt "$MAX_FILES" ]; then echo "[WARN] 变更文件数超过软阈值"; OVER=1; fi

if [ "$OVER" -eq 1 ]; then
  if [ "$STRICT" -eq 1 ]; then
    echo "[FAIL] --strict 模式下超阈值即失败" >&2
    exit 1
  fi
  echo "[提醒] 超阈值不阻断，由评审者判断是否要求拆分；D 类改动一律独立 PR"
fi

echo "体积检查通过"
exit 0
