# 支持矩阵

## 0.4.0

Windows x64 本地执行了 JS、Wasm-GC、Wasm 及 MinGW Native 同步子集，每个目标通过同一套 150 项核心测试。MoonetUI 在前三个目标各通过 14 项组件测试和一项上游示例，另有 13 帧 xterm.js 回放。选区与复制的区别见[接入约定](API.md#从两个屏幕位置取原文)。

[三平台验证](https://github.com/3518936226-afk/MoonReflow/actions/runs/52135211043)使用提交 `0412afe`。每个平台各跑同一组 150 项核心测试，包含原版 Native。完整步骤和校验范围见[线上回执](../evidence/0.4.0/ci.json)。其他提交的状态见 [GitHub Actions](https://github.com/3518936226-afk/MoonReflow/actions/workflows/verify.yml)。

| 平台 | 编译目标 | 另外验证的内容 |
|---|---|---|
| [Ubuntu 24.04 x86-64](https://github.com/3518936226-afk/MoonReflow/actions/runs/52135211043/job/161211070122) | JS、Wasm-GC、Wasm、Native | 三种无头浏览器、安装包和解压后的接入示例、宿主 Native 与 JS 终端轨迹 |
| [Windows Server 2025 x64](https://github.com/3518936226-afk/MoonReflow/actions/runs/52135211043/job/161211070690) | JS、Wasm-GC、Wasm、MSVC Native | 公共 API、README 示例、独立包消费者和 JS 接口 |
| [macOS 15 Apple Silicon](https://github.com/3518936226-afk/MoonReflow/actions/runs/52135211043/job/161211070447) | JS、Wasm-GC、Wasm、Native | 确认 arm64 架构，验证同一套接口、示例与消费者 |

浏览器验证使用无头引擎与模拟剪贴板，手机真机和实际用户的系统授权仍需单独验证。

## 0.3.2 发布前的本地记录

下表只记录当时的本地验证范围。0.3.2 后续已公开，可在 [GitHub](https://github.com/3518936226-afk/MoonReflow) 查看代码。已发布版本的安装命令见 [README](../README.md)。

| 层 | 已实际验证 | 仍未覆盖 |
|---|---|---|
| MoonBit JS、Wasm-GC、Wasm | Windows x64 各 141 项，同一库 ZIP 的下游程序和降限测试各在三个后端执行 | 移动真机、macOS |
| Linux Native | 本机 QEMU x86_64 虚拟机，原版 MoonBit SDK、core 和 GCC。141 项库测试、独立消费者、OpenSeek 19 项、MoonetUI 11 项和 1 项上游示例。终端输出与 JS 逐字节一致 | 物理 Linux 主机、远程 CI、真实终端输入法和字体 |
| Windows Native | GCC 15.2 同步子集 141 项 | 完整的官方 Windows 运行时需要 MSVC 兼容工具链。已配置手动 CI，未取得运行记录 |
| 字素与格宽 | Unicode 17 的 766 个官方边界样例、3,944 个完全限定 Emoji。宿主可测量绘制结果，默认每段至多 259 次，无法放置时可返回 `None` | 字体像素、语言断词、双向重排和所有终端一致性 |
| OpenSeek | 固定源码局部接入，Wasm 和 Linux Native 各 19 项，含 697 组纯文本对照、颜色、光标、旧帧持有者 | 完整应用、联网会话和上游采用 |
| MoonetUI 0.6.1 | 独立 Widget 模块，四后端各 11 项和 1 项上游示例。Windows ConPTY 体验 5 帧对照与 15 帧操作。App、Headless、VT 和 xterm.js 回放 13 帧 | 真实交互设备、其他版本和外部维护者使用 |
| 行内颜色 | MoonBit、JS、TypeScript、CLI、离线阅读器及两套宿主。前景色和粗体，可跨包、回滚、单独改色 | 完整 VT、光标覆写、真彩、背景和链接。纯文本 CLI 不发出控制码 |
| 浏览器 | Playwright 的 Chromium 和 WebKit 离线运行主界面与终端回放，触摸视口和键盘。独立调色示例在 Chromium 运行 | Windows Firefox 启动失败。未验证 Safari、移动真机或任意系统浏览器 |
| JS / Node | 打包库 11 项、CLI 7 项、TypeScript 严格检查、真实彩色样本 | npm 分发、稳定的跨进程协议 |
| 公开状态 | 本地提交、许可、压缩包、可运行的 CI 配置 | 公开 GitHub 历史、远程 CI、Mooncakes 发布、第三方采用、赛事验收 |

同一组断言在不同后端重跑，数字不可相加作为独立场景数。见 [验证方法](VERIFICATION.md)、[适用边界](LIMITATIONS.md) 和 [Linux 串口输出](../evidence/0.3.2/linux-native.txt)。
