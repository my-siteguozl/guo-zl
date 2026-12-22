#!/usr/bin/env bash
# 部署验证脚本：检查本地配置完整性 + 线上页面可访问性与内容一致性
# 用法：bash verify.sh
set -uo pipefail

cd "$(dirname "${BASH_SOURCE[0]}")"
FAILED=0

if [ -f config.env ]; then
  tr -d '\r' < config.env > config.env.tmp
  set -a
  # shellcheck disable=SC1091
  . ./config.env.tmp
  set +a
  rm -f config.env.tmp
fi

echo "=== 一、本地配置检查 ==="
for f in index.html .gitignore .nojekyll .github/workflows/deploy.yml; do
  if [ -f "$f" ]; then
    echo "  [通过] $f 存在"
  else
    echo "  [失败] $f 缺失"
    FAILED=1
  fi
done

if grep -q 'actions/deploy-pages@v4' .github/workflows/deploy.yml 2>/dev/null \
   && grep -q 'id-token: write' .github/workflows/deploy.yml 2>/dev/null; then
  echo "  [通过] 工作流包含 Pages 部署动作与必需权限"
else
  echo "  [失败] 工作流缺少 deploy-pages 动作或必需权限"
  FAILED=1
fi

REPO_URL="${REPO_URL:-}"
if [ -z "$REPO_URL" ] || [[ "$REPO_URL" == *"github.com/用户名/"* ]]; then
  echo "  [未就绪] REPO_URL 尚未填写为真实仓库地址"
else
  echo "  [通过] REPO_URL 已设置：$REPO_URL"
fi

echo ""
echo "=== 二、线上页面检查 ==="
if [ -z "$REPO_URL" ] || [[ "$REPO_URL" == *"github.com/用户名/"* ]]; then
  echo "  [跳过] 填写真实 REPO_URL 后自动验证线上地址"
else
  OWNER_REPO="$(echo "$REPO_URL" | sed -E 's#^https?://[^/]+/##; s#^git@github.com:##; s#\.git/?$##; s#/$##')"
  SITE_URL="${SITE_URL:-https://${OWNER_REPO%%/*}.github.io/${OWNER_REPO##*/}/}"
  EXPECTED_TITLE="$(grep -o '<title>[^<]*</title>' index.html | head -1 || true)"
  echo "  目标地址：$SITE_URL"
  HTTP_CODE="$(curl -sS -L -m 20 -o /tmp/ghpages_check.html -w '%{http_code}' "$SITE_URL" 2>/dev/null || echo '000')"
  if [ "$HTTP_CODE" != "200" ]; then
    echo "  [失败] HTTP 状态码为 $HTTP_CODE（预期 200）。若首次部署，请等待 Actions 完成或检查 Pages 设置"
    FAILED=1
  elif [ -n "$EXPECTED_TITLE" ] && grep -qF "$EXPECTED_TITLE" /tmp/ghpages_check.html; then
    echo "  [通过] HTTP 200，页面标题与本地 index.html 一致：$EXPECTED_TITLE"
  else
    echo "  [警告] HTTP 200，但页面内容与本地 index.html 不一致（可能未替换为你的站点，或存在缓存）"
    FAILED=1
  fi
  rm -f /tmp/ghpages_check.html
fi

echo ""
if [ "$FAILED" -eq 0 ]; then
  echo "结果：本地配置检查全部通过；线上检查按配置状态执行完毕。"
else
  echo "结果：存在未通过项，请按上方提示处理。"
  exit 1
fi
