#!/usr/bin/env bash
# 一键部署脚本：提交当前目录内容并推送到 GitHub，由 Actions 自动发布到 GitHub Pages
# 用法：bash deploy.sh
set -euo pipefail

cd "$(dirname "${BASH_SOURCE[0]}")"

# 读取 config.env（兼容 Windows CRLF 换行）
if [ -f config.env ]; then
  tr -d '\r' < config.env > config.env.tmp
  set -a
  # shellcheck disable=SC1091
  . ./config.env.tmp
  set +a
  rm -f config.env.tmp
fi

REPO_URL="${REPO_URL:-}"
BRANCH="${BRANCH:-main}"

if [ -z "$REPO_URL" ] || [[ "$REPO_URL" == *"github.com/用户名/"* ]]; then
  echo "[错误] 尚未填写真实仓库地址。请把 config.env.example 复制为 config.env，"
  echo "       并设置 REPO_URL=https://github.com/<你的用户名>/<仓库名>.git"
  exit 1
fi

# 初始化仓库（若尚未初始化）
if [ ! -d .git ]; then
  echo "[1/5] 初始化 Git 仓库"
  git init -b "$BRANCH"
else
  echo "[1/5] 检测到已有 Git 仓库"
fi

# 配置本地 Git 身份（优先使用 config.env，其次沿用已有配置）
if [ -n "${GIT_USER_NAME:-}" ] && [ -n "${GIT_USER_EMAIL:-}" ]; then
  git config user.name "$GIT_USER_NAME"
  git config user.email "$GIT_USER_EMAIL"
fi
if [ -z "$(git config user.name || true)" ] || [ -z "$(git config user.email || true)" ]; then
  echo "[错误] 未配置 Git 提交身份。请执行："
  echo '       git config --global user.name "你的名字"'
  echo '       git config --global user.email "你的邮箱@example.com"'
  echo "       或在 config.env 中填写 GIT_USER_NAME 与 GIT_USER_EMAIL"
  exit 1
fi

# 配置远程仓库
echo "[2/5] 设置远程仓库 origin"
if git remote get-url origin >/dev/null 2>&1; then
  git remote set-url origin "$REPO_URL"
else
  git remote add origin "$REPO_URL"
fi

# 提交改动
echo "[3/5] 暂存并提交文件"
git add -A
if git diff --cached --quiet; then
  echo "      没有新的改动，跳过 commit"
else
  git commit -m "Deploy site: $(date '+%Y-%m-%d %H:%M:%S')"
fi

# 推送
echo "[4/5] 推送到 origin/$BRANCH"
git push -u origin "$BRANCH"

# 输出验证入口
OWNER_REPO="$(echo "$REPO_URL" | sed -E 's#^https?://[^/]+/##; s#^git@github.com:##; s#\.git/?$##; s#/$##')"
if [ -z "${SITE_URL:-}" ]; then
  SITE_URL="https://${OWNER_REPO%%/*}.github.io/${OWNER_REPO##*/}/"
fi
echo "[5/5] 推送完成"
echo "      仓库地址：https://github.com/${OWNER_REPO}"
echo "      工作流页：https://github.com/${OWNER_REPO}/actions"
echo "      预期网址：${SITE_URL}"
echo "      提示：首次部署需在仓库 Settings > Pages > Build and deployment 中选择 GitHub Actions"
echo "      部署完成后执行 bash verify.sh 验证线上页面"
