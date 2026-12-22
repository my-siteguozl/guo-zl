# GitHub 部署配置说明

## 一、配置确认（基于当前工作区实测）

- **项目类型**：当前工作区 `E:/wukbay/2026-12-21-16-33-56` 为空目录，无源码、无 `.git`。按「静态网站（HTML/CSS/JS）」配置，并已附带一个可直接部署的 `index.html` 验证页；替换该文件即可发布你自己的网站。
- **仓库地址**：尚未填写。请在 `config.env` 中设置 `REPO_URL=https://github.com/<用户名>/<仓库名>.git`。
- **目标部署方式**：GitHub Pages（由 GitHub Actions 自动构建发布，免费、无需独立服务器）。

## 二、现有配置与环境检查结果

| 检查项 | 结果 | 说明 |
| --- | --- | --- |
| 项目文件 | 空目录 | 原有 `.git`、`.gitignore`、工作流均不存在 |
| Git | 已安装 2.55.0 | 可用 |
| Git 提交身份 | 未配置 | `user.name` / `user.email` 均为空，提交前必须设置 |
| SSH Key | 无 | `~/.ssh` 目录不存在 |
| Git 凭据助手 | 未配置 | 推送时无法复用登录凭据 |
| `gh` 命令行 | 未安装 | 不影响网页部署，仅影响命令行查日志 |
| Node.js / npm | 已安装 v22.23.4 / 10.9.9 | 后续切换 Vue/React 项目可直接构建 |
| Python | 已安装 3.13.14 | 可用 |
| 访问 github.com | 当前网络超时 | 需确认代理或网络连通后再推送 |

## 三、已补齐的文件

- `.github/workflows/deploy.yml`：push 到 `main` 或手动触发时，自动上传站点文件并调用 `actions/deploy-pages@v4` 发布；已声明 `contents: read`、`pages: write`、`id-token: write` 三项必需权限。文件内含前端框架构建步骤的注释模板。
- `.gitignore`：排除 `node_modules/`、`dist/`、`.env`、`config.env`、密钥文件与系统临时文件，避免敏感信息入库。
- `.nojekyll`：禁止 GitHub Pages 调用 Jekyll 处理，避免下划线开头目录被忽略。
- `index.html`：可直接部署的验证首页，用于确认整条链路是否打通。
- `config.env.example`：仓库地址、分支、Git 身份、站点网址的配置模板。
- `deploy.sh` / `deploy.bat`：一键初始化仓库、提交并推送（分别适用于 Git Bash 与 Windows 命令提示符）。
- `verify.sh`：本地配置检查 + 线上 HTTP 200 与页面标题一致性验证。

## 四、部署流程

1. **创建 GitHub 仓库**：登录 GitHub → New repository → 填写仓库名（建议公开）→ **不要**勾选 README / .gitignore / License（避免与本地文件冲突）→ Create repository。
2. **填写配置**：把 `config.env.example` 复制为 `config.env`，填入：
   ```
   REPO_URL=https://github.com/<你的用户名>/<仓库名>.git
   BRANCH=main
   GIT_USER_NAME=<你的名字>
   GIT_USER_EMAIL=<你的邮箱>
   ```
   `config.env` 已被 `.gitignore` 忽略，不会上传。
3. **配置登录凭据（二选一）**：
   - HTTPS + Personal Access Token：GitHub → Settings → Developer settings → Personal access tokens → Tokens (classic) → Generate new token，勾选 `repo`（若用细粒度 token，需仓库 Contents: Read/Write、Workflows: Read/Write、Metadata: Read），保存令牌；推送时用户名填 GitHub 账号，密码填令牌。Windows 可执行 `git config --global credential.helper manager` 让系统记住凭据。
   - SSH Key：执行 `ssh-keygen -t ed25519 -C "你的邮箱"`，把 `~/.ssh/id_ed25519.pub` 内容添加到 GitHub → Settings → SSH and GPG keys → New SSH key；`REPO_URL` 改为 `git@github.com:<用户名>/<仓库名>.git`。
4. **开启 Pages 的 Actions 来源**：仓库 → Settings → Pages → Build and deployment → Source 选择 **GitHub Actions**（首次部署必须手动选一次）。
5. **推送部署**：在本目录执行 `bash deploy.sh`（或双击 `deploy.bat`）。脚本会自动 `git init`、提交并推送到 `main`。
6. **查看发布结果**：仓库 → Actions → 点击最新的 "Deploy to GitHub Pages" 工作流，等待 `build` 与 `deploy` 两个作业变绿。首次发布通常需要 1–3 分钟。

## 五、验证方法

- **本地配置自检**：执行 `bash verify.sh`，确认 4 个必需文件存在、工作流权限与动作正确、`REPO_URL` 已填写。
- **Actions 状态**：在仓库 Actions 页确认最新运行为绿色对勾；若失败，点开对应步骤查看红色日志（常见为权限不足或 Pages 来源未选）。
- **线上访问**：打开 `https://<用户名>.github.io/<仓库名>/`，应看到 "GitHub Pages 部署成功"。填入 `REPO_URL` 后执行 `bash verify.sh` 会自动校验 HTTP 200 且页面标题与本地 `index.html` 一致。
- **命令行复核**：`curl -I https://<用户名>.github.io/<仓库名>/` 应返回 `HTTP/2 200`。
- **更新验证**：修改 `index.html` → 再次执行 `bash deploy.sh` → 等待新的 Actions 运行完成 → 刷新页面确认内容更新（若未变化，等待 1–2 分钟或强制刷新清缓存）。

## 六、目前缺少的信息与权限要求

**必须由你补充的信息（无法从本机推断）**：
1. GitHub 用户名与仓库名（或已有仓库的完整 URL）。
2. GitHub 登录凭据：Personal Access Token 或 SSH Key（本机当前两者都没有）。
3. 确认 GitHub 账号对该仓库具备写权限；若部署到组织仓库，还需组织允许 Actions 部署到 Pages（Settings → Pages → Deployment branch policies）。

**必须开启的权限/设置**：
- Token 的 `repo` 权限（或细粒度 token 的 Contents 读写、Workflows 读写、Metadata 只读）。
- 仓库 Settings → Pages → Source 设为 **GitHub Actions**；工作流中的 `pages: write` 与 `id-token: write` 由 GitHub 自动授予，无需手动添加密钥。
- 若当前网络无法访问 github.com，需先排查代理或网络策略，否则推送与 Actions 均无法执行。

## 七、常见问题

- **推送提示 `Authentication failed`**：密码栏不能用账号登录密码，必须使用 Personal Access Token，或改用 SSH remote。
- **Actions 显示 `404: Not Found` / Pages 未构建**：Settings → Pages 的 Source 未选 GitHub Actions，或分支不是 `main`。
- **页面显示 404 但 Actions 成功**：检查 `upload-pages-artifact` 的 `path`；静态站点为 `.`，前端框架构建产物为 `./dist`，且 `dist` 下必须有 `index.html`。
- **改用 Vue / React 项目**：把源码放入本目录，取消 `deploy.yml` 中 Node 安装、依赖安装、构建三步的注释，将 `path` 改为 `./dist`，再执行 `bash deploy.sh`。
- **部署到项目子路径**（如 `https://<用户名>.github.io/<仓库名>/`）：前端框架需把路由 base / `vite.config.js` 的 `base` 设为 `'/<仓库名>/'`，否则静态资源会 404。
