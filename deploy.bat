@echo off
chcp 65001 >nul
setlocal enabledelayedexpansion
cd /d "%~dp0"

REM 读取 config.env（KEY=VALUE 格式）
if exist config.env (
  for /f "usebackq tokens=1,* delims==" %%a in ("config.env") do (
    set "KEY=%%a"
    if not "!KEY:~0,1!"=="#" if not "!KEY!"=="" (
      set "%%a=%%b"
    )
  )
)

if "%REPO_URL%"=="" (
  echo [错误] 尚未填写真实仓库地址。请把 config.env.example 复制为 config.env，
  echo        并设置 REPO_URL=https://github.com/你的用户名/仓库名.git
  exit /b 1
)

if "%BRANCH%"=="" set BRANCH=main

if not exist .git (
  echo [1/5] 初始化 Git 仓库
  git init -b %BRANCH%
) else (
  echo [1/5] 检测到已有 Git 仓库
)

if not "%GIT_USER_NAME%"=="" if not "%GIT_USER_EMAIL%"=="" (
  git config user.name "%GIT_USER_NAME%"
  git config user.email "%GIT_USER_EMAIL%"
)
for /f "delims=" %%i in ('git config user.name 2^>nul') do set "GNAME=%%i"
for /f "delims=" %%i in ('git config user.email 2^>nul') do set "GMAIL=%%i"
if "%GNAME%"=="" (
  echo [错误] 未配置 Git 提交身份，请执行：
  echo        git config --global user.name "你的名字"
  echo        git config --global user.email "你的邮箱@example.com"
  exit /b 1
)
if "%GMAIL%"=="" (
  echo [错误] 未配置 Git 提交邮箱，请执行：
  echo        git config --global user.email "你的邮箱@example.com"
  exit /b 1
)

echo [2/5] 设置远程仓库 origin
git remote get-url origin >nul 2>&1
if errorlevel 1 (git remote add origin "%REPO_URL%") else (git remote set-url origin "%REPO_URL%")

echo [3/5] 暂存并提交文件
git add -A
git diff --cached --quiet
if errorlevel 1 (
  git commit -m "Deploy site"
) else (
  echo       没有新的改动，跳过 commit
)

echo [4/5] 推送到 origin/%BRANCH%
git push -u origin %BRANCH%
if errorlevel 1 (
  echo [错误] 推送失败，请检查网络与 GitHub 登录凭据（SSH Key 或 Token）
  exit /b 1
)

echo [5/5] 推送完成，请到仓库 Actions 页面查看部署进度
echo       首次部署需在 Settings ^> Pages ^> Build and deployment 中选择 GitHub Actions
endlocal
