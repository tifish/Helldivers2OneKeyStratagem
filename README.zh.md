# Helldivers 2 一键战略

[English](README.md) | 简体中文

面向 Windows 的 **《绝地潜兵 2》（Helldivers 2）辅助工具**：支持通过单个快捷键或麦克风语音一键呼叫战略配备，内置多套配装方案管理、唤醒词与识别阈值校准、自定义语音别名及语音播报提示。

**下载**：[Windows 一键安装 (install.cmd)](https://cnb.cool/tifish-dev/Helldivers2OneKeyStratagem/-/releases/download/latest/install.cmd) | [Windows 便携版 (zip)](https://cnb.cool/tifish-dev/Helldivers2OneKeyStratagem/-/releases/download/latest/Helldivers2OneKeyStratagem-win-x64.zip)

## 核心特色

### 一键快捷键呼叫
- **单键秒发战略指令**：将常用战略绑定到快捷键，自动模拟按住呼出键并依次输入方向序列（支持 `WASD` 与 `上下左右`，强烈推荐在游戏内改用方向键以便跑动中呼叫）。
- **多套配置随时切换**：支持保存、另存和删除多套战略组合，按任务类型一键切换配装。

### 麦克风语音呼叫与识别校准
- **解放双手语音呼叫**：直接通过麦克风念出战略名称触发呼叫，也支持通过语音设置快捷键槽位。
- **精准防误触控制**：支持设置可选唤醒词、通过三步朗读向导自动校准识别阈值、手动选择麦克风，右键任意战略即可自定义语音呼叫别名。
- **语音状态悬浮窗**：可选开启语音识别信息窗口并支持点击穿透，局内实时确认识别文字与置信度。

### 语音播报、双语界面与自动更新
- **呼叫语音反馈**：呼叫战略时可播放对应名称语音，支持切换多种声优语音包。
- **中英文界面与语音识别**：支持独立选择界面语言与语音识别语言。
- **双源自动更新**：支持腾讯 CNB / GitHub 双镜像自动检测、SHA-256 校验与一键更新。

## 使用提示

- 首次使用前请确保触发键与方向键（`WASD` 或 `上下左右`）与游戏内按键一致，并将游戏内战略列表按键设为 **按住**。
- 运行需要 Windows x64 与 .NET 10 运行时（缺失时 `install.cmd` 或 `Setup.cmd` 会自动引导安装）。

## 开发与许可

基于 .NET 10 + Avalonia 构建（`Helldivers2OneKeyStratagem.sln`）。

许可证：[Apache-2.0](LICENSE)
