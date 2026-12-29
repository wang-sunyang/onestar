#!/usr/bin/env bash
# 变更策略门禁：检查 PR 描述是否满足 docs/engineering/change-policy.md 第二节的要求。
#
# 用法：
#   scripts/check-changeset.sh [PR 正文文件]
#   PR_BODY_FILE=pr.md scripts/check-changeset.sh
#   GITHUB_EVENT_PATH 存在时（Actions 环境）自动从事件里取 PR 正文与标题
#
# 退出码：
#   0  通过
#   1  不满足要求（阻断）
#   2  用法错误或环境缺失（阻断）
#
# 本地验证命令（四条，期望退出码依次为 0 / 1 / 0 / 1）：
#   A 类通过：
#     printf '## 变更分类\n- [x] A 治理类\n' > a.md && scripts/check-changeset.sh a.md ; echo $?
#   B 类缺维护者确认行（阻断）：
#     printf '## 变更分类\n- [x] B 内部改动\n- 为什么这不是行为变更：纯重命名\n' > b.md ; scripts/check-changeset.sh b.md ; echo $?
#   B 类带确认行（通过）：
#     printf '## 变更分类\n- [x] B 内部改动\n- 为什么这不是行为变更：纯重命名\nno-changeset-approved-by: 王孙阳\n' > c.md && scripts/check-changeset.sh c.md ; echo $?
#   C 类未勾版本影响（阻断）：
#     printf '## 变更分类\n- [x] C 功能改动\n' > d.md ; scripts/check-changeset.sh d.md ; echo $?

set -uo pipefail

FAIL=0
fail() { printf '\033[31m[FAIL]\033[0m %s\n' "$*" >&2; FAIL=1; }
info() { printf '\033[36m[INFO]\033[0m %s\n' "$*"; }
ok()   { printf '\033[32m[ OK ]\033[0m %s\n' "$*"; }

# ---------- 取 PR 正文 ----------
BODY=""
if [ "$#" -ge 1 ] && [ -n "${1:-}" ]; then
  BODY_FILE="$1"
elif [ -n "${PR_BODY_FILE:-}" ]; then
  BODY_FILE="$PR_BODY_FILE"
elif [ -n "${GITHUB_EVENT_PATH:-}" ] && [ -f "${GITHUB_EVENT_PATH}" ]; then
  BODY_FILE="$(mktemp)"
  if command -v python3 >/dev/null 2>&1; then
    python3 - "$GITHUB_EVENT_PATH" > "$BODY_FILE" <<'PY'
import json, sys
with open(sys.argv[1], encoding="utf-8") as f:
    ev = json.load(f)
pr = ev.get("pull_request") or {}
print(pr.get("body") or "")
PY
  else
    fail "缺少 python3，无法解析 GITHUB_EVENT_PATH；请改用 PR_BODY_FILE"
    exit 2
  fi
else
  echo "用法：$0 <PR 正文文件>，或设置 PR_BODY_FILE，或在 Actions 中由 GITHUB_EVENT_PATH 提供" >&2
  exit 2
fi

if [ ! -f "$BODY_FILE" ]; then
  fail "PR 正文文件不存在：$BODY_FILE"
  exit 2
fi
BODY="$(cat "$BODY_FILE")"
if [ -z "$(printf '%s' "$BODY" | tr -d '[:space:]')" ]; then
  fail "PR 正文为空：至少需要写明变更分类"
  exit 1
fi

# 去掉 HTML 注释后再做判定（模板里的引导注释不算声明）
DESC="$(printf '%s' "$BODY" | sed ':a;N;$!ba;s/<!--.*-->//g')"
if printf '%s' "$DESC" | grep -q '<!--'; then
  : # 跨行注释未闭合时保留原文，由后续判定兜底
  DESC="$BODY"
fi

# ---------- 1. 分类声明 ----------
CLS=""
for c in A B C D; do
  if printf '%s' "$DESC" | grep -Eq "^[[:space:]]*[-*][[:space:]]*\[[xX]\][[:space:]]*${c}[[:space:]]"; then
    CLS="$c"
  fi
done
if [ -z "$CLS" ]; then
  fail "缺少变更分类：请在「## 变更分类」下勾选 A/B/C/D 之一（见 change-policy 第二节）"
else
  ok "变更分类：$CLS 类"
fi

# ---------- 2. A 类不得夹带代码改动 ----------
if [ "$CLS" = "A" ]; then
  if git rev-parse --git-dir >/dev/null 2>&1 && git rev-parse --verify -q origin/main >/dev/null 2>&1; then
    CHANGED="$(git diff --name-only origin/main...HEAD 2>/dev/null || true)"
    if [ -n "$CHANGED" ]; then
      NON_GOV="$(printf '%s\n' "$CHANGED" | grep -Ev '^(docs/|scripts/|\.github/|README\.md$|README\.zh-CN\.md$|CONTRIBUTING\.md$|GOVERNANCE\.md$|AGENTS\.md$|AUTHORS\.md$|\.mailmap$|LICENSE$|TRADEMARK\.md$)' || true)"
      if [ -n "$NON_GOV" ]; then
        fail "声明为 A 治理类，但含非治理路径改动："
        printf '%s\n' "$NON_GOV" | sed 's/^/       /' >&2
      else
        ok "A 类改动全部落在治理路径内"
      fi
    fi
  else
    info "无法比较 origin/main，跳过 A 类路径核对（本地首次运行需先 fetch）"
  fi
fi

# ---------- 3. B 类 no-changeset 必须带维护者确认行 ----------
if [ "$CLS" = "B" ]; then
  APPROVED="$(printf '%s' "$DESC" | grep -E '^[[:space:]]*no-changeset-approved-by:[[:space:]]*\S' | head -1 || true)"
  REASON="$(printf '%s' "$DESC" | grep -E '^[[:space:]]*[-*][[:space:]]*为什么(这)?不是行为变更[：:][[:space:]]*\S' | head -1 || true)"
  if [ -z "$REASON" ]; then
    fail "B 类必须写明「为什么这不是行为变更」并列出受影响模块"
  else
    ok "已说明 no-changeset 理由"
  fi
  if [ -z "$APPROVED" ]; then
    fail "B 类声明 no-changeset 时缺少维护者确认行：no-changeset-approved-by: <姓名或评论链接>（提交者自填无效，须维护者写入）"
  else
    VALUE="$(printf '%s' "$APPROVED" | sed -E 's/^[[:space:]]*no-changeset-approved-by:[[:space:]]*//; s/[[:space:]]*$//')"
    case "$VALUE" in
      "<"*|""|"待"*|"TODO"*|"todo"*|"xxx"*|"XXX"*)
        fail "no-changeset-approved-by 的值看起来是占位符：「$VALUE」"
        ;;
      *)
        ok "维护者确认行存在：$VALUE"
        ;;
    esac
  fi
fi

# ---------- 4. C/D 类的版本契约 ----------
if [ "$CLS" = "C" ] || [ "$CLS" = "D" ]; then
  printf '%s' "$DESC" | grep -Eq '^[[:space:]]*[-*][[:space:]]*\[[xX]\][[:space:]]*`?versionName`?[[:space:]]*递增' \
    || fail "${CLS} 类必须递增 versionName"
  printf '%s' "$DESC" | grep -Eq '^[[:space:]]*[-*][[:space:]]*\[[xX]\][[:space:]]*`?versionCode`?[[:space:]]*递增' \
    || fail "${CLS} 类必须递增 versionCode"
  printf '%s' "$DESC" | grep -Eq '^[[:space:]]*[-*][[:space:]]*\[[xX]\][[:space:]]*`?CHANGELOG\.md`?[[:space:]]*已更新' \
    || fail "${CLS} 类必须更新 CHANGELOG.md"
  printf '%s' "$DESC" | grep -Eq '^[[:space:]]*[-*][[:space:]]*\[[xX]\][[:space:]]*`?assets/COPYRIGHT\.txt`?' \
    || fail "${CLS} 类必须同步 assets/COPYRIGHT.txt 的「本版本」行"
fi

# ---------- 5. D 类必须有 ADR ----------
if [ "$CLS" = "D" ]; then
  printf '%s' "$DESC" | grep -Eq 'ADR-[0-9]{4}' \
    || fail "D 类破坏性改动必须在 PR 正文引用已接受的 ADR 编号（形如 ADR-0004）"
  if git rev-parse --git-dir >/dev/null 2>&1 && git rev-parse --verify -q origin/main >/dev/null 2>&1; then
    ADR_ADDED="$(git diff --name-only --diff-filter=A origin/main...HEAD 2>/dev/null | grep -E '^docs/adr/[0-9]{4}-' || true)"
    [ -n "$ADR_ADDED" ] || info "本次未新增 ADR 文件；若沿用既有 ADR，请在正文给出编号"
  fi
fi

echo
if [ "$FAIL" -eq 0 ]; then
  echo "变更策略门禁通过"
  exit 0
fi
echo "变更策略门禁失败：按上面 [FAIL] 逐条修 PR 描述或补齐版本改动" >&2
exit 1
