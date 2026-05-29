# codex-session-picker

一个给 Codex CLI 补历史会话管理的小工具。

它会扫描本地 `~\.codex\sessions` 目录下的 `rollout-*.jsonl` 会话文件，按时间列出历史会话，并支持：

- 按编号选择会话
- 按完整 session id 选择会话
- 自动切回该会话原本的工作目录
- 直接执行 `codex resume <session-id>` 恢复对话

适合经常同时开多个 Codex 会话、隔一段时间还要继续之前上下文的人。

## 文件说明

仓库内一共 3 个脚本：

- `codex-session-picker.ps1`：核心逻辑
- `codex-session-picker.cmd`：Windows 命令行入口
- `csp.cmd`：更短的快捷命令

## 使用方式

这 3 个脚本**需要放到 Codex 的 sessions 目录里**：

```powershell
C:\Users\你的用户名\.codex\sessions
```

例如：

```powershell
C:\Users\DELL\.codex\sessions
```

原因很简单：脚本会以它自己所在的目录作为 sessions 根目录，递归扫描其中的历史会话文件。

放好之后，直接运行：

```powershell
csp
```

或者：

```powershell
codex-session-picker.cmd
```

就会看到类似下面的历史会话列表：

```text
Codex sessions under C:\Users\DELL\.codex\sessions

  No.  Date                 Name
  ----- ------------------- ----------------------------------------
    1   2026-05-29 20:45:45 D:\Files\myCode\some-project
    2   2026-05-29 12:50:24 C:\Users\DELL
    3   2026-05-28 22:42:34 D:\A下载\demo
```

之后：

- 输入编号：恢复对应会话
- 输入完整 session id：恢复对应会话
- 直接回车或输入 `q`：退出

## 强烈建议：添加到环境变量

为了让它更顺手，推荐把下面这个目录加入系统环境变量 `PATH`：

```powershell
C:\Users\你的用户名\.codex\sessions
```

这样以后在任意命令行窗口里都可以直接输入：

```powershell
csp
```

不需要先切换目录。

## 安装步骤

1. 下载或克隆本仓库
2. 将这 3 个脚本复制到 `C:\Users\你的用户名\.codex\sessions`
3. 可选：把 `C:\Users\你的用户名\.codex\sessions` 加入 `PATH`
4. 在终端中执行 `csp`

## 运行要求

- Windows
- 已安装 Codex CLI，且 `codex` 命令可直接调用
- 本地存在 `~\.codex\sessions` 历史会话目录
- PowerShell 可运行脚本

说明：

- `cmd` 包装脚本已经使用 `-ExecutionPolicy Bypass` 调用核心脚本，通常不需要你额外修改执行策略

## 工作原理

脚本会递归扫描 `sessions` 目录下的 `rollout-*.jsonl` 文件，并读取每个文件的首条 JSON 记录。

如果该记录中包含：

- `session_meta`
- `payload.id`
- `payload.cwd`
- `payload.timestamp`

就会把它整理成一个可选择的历史会话条目，并按时间倒序显示。

选中后会执行两件事：

1. 如果原工作目录仍然存在，先切回该目录
2. 运行 `codex resume <session-id>`

## 可选参数

核心脚本支持：

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\codex-session-picker.ps1 -ListOnly
```

作用是：

- 只列出历史会话
- 不进入交互选择

## 适用场景

- 前一天写到一半，第二天继续
- 同时维护多个项目会话，不想手动记 session id
- 想快速查看最近在哪些目录里开过 Codex
- 想恢复之前某次已经中断的上下文

## 已知限制

- 当前主要面向 Windows
- 依赖 Codex 本地会话文件格式中存在 `session_meta`
- 如果未来 Codex 修改了本地 sessions 存储结构，脚本可能需要同步调整

## 建议

如果你平时经常用 Codex，强烈建议：

- 把脚本放到 `~\.codex\sessions`
- 把 `~\.codex\sessions` 加到 `PATH`
- 之后直接用 `csp` 作为历史会话入口

这样基本就把官方暂时缺失的“历史会话管理”补上了。
