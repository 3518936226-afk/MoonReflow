# 来源和再分发说明

- 0.4.0 的选区参考 [xterm.js 选择服务](https://github.com/xtermjs/xterm.js/blob/master/src/browser/services/SelectionService.ts) 合并视觉折行的行为，使用 MoonReflow 的源行坐标和字素扫描器独立实现。MoonetUI 示例参考 [Grafana Explore 的日志上下文](https://grafana.com/docs/grafana/latest/datasources/loki/query-editor/#show-log-context) 交互，以本地记录编号定位。两项均未移入上游源代码或新增运行依赖。

- 本仓库原创部分采用 [Apache License 2.0](LICENSE)。编译后的浏览器和 JS 产物含由 MoonBit 工具链生成的运行时代码，保留 [MoonBit core 声明](NOTICE-MOONBIT)。SDK 本身未打入源码包。
- Unicode 属性表和测试向量来自 [Unicode 17.0.0](https://www.unicode.org/Public/17.0.0/) 和 [Emoji 测试数据](https://www.unicode.org/Public/17.0.0/emoji/emoji-test.txt)。Unicode 数据适用 [Unicode 许可](LICENSE-UNICODE)。原始压缩输入保存在 fixtures，转换过程见 完整源码中的 `tools/unicode_data.py`。分簇参考 [UAX #29](https://www.unicode.org/reports/tr29/tr29-47.html)，宽度分类参考 [UAX #11](https://www.unicode.org/reports/tr11/tr11-44.html)，UTF-8 参考 [RFC 3629](https://www.rfc-editor.org/rfc/rfc3629#section-4)。宽度选择和替换策略由本项目规定。
- [OpenSeek](https://github.com/moonbitlang/openseek/tree/9b5f058a1642527a545d9e676281800f63c2ddab) 的局部测试源码及其 tty、displaytext、unicodewidth、unicode-segmentation 依赖仅用于离线验证。版本、来源、Apache-2.0 许可及文件摘要见 完整源码中的 `integration/openseek/lock.json`，原许可随 integration/openseek/sources.zip 保留。新增宿主清单和适配器由本项目提供。没有上游背书。
- bench/baseline 存放本项目早期提交的可构建快照。外部标准、其他项目文档和研究条目链接详见 源码中的 `docs/ECOSYSTEM.md`。没有随包提供 Python、Node、Chromium、TypeScript 或 FFmpeg。regex、wcwidth、Playwright 与 imageio-ffmpeg 仅在开发环境使用。
- 演示中的月面观测文字为项目自建模拟数据。演示不包含用户文件或第三方实际对话。
- 可选组件使用 [MoonetUI](https://mooncakes.io/docs/moonbitstack/moonetui@0.6.1)。依赖的 26 个 Mooncakes 文件及 [xterm.js](https://github.com/xtermjs/xterm.js) 的 `@xterm/headless` 用于本地构建与验证。版本、许可和摘要见完整源码中的 `integration/moonetui/lock.json`。脚本显式请求 `--fetch` 时才下载，核心库包和主阅读器不包含这些依赖。可选的 `TerminalReplay.html` 内嵌 xterm.js 6.0.0 及 MIT 许可，见完整源码中的 `integration/moonetui/LICENSE-XTERM`。页面加载本地生成的终端输出记录。
- `sample.ansi` 是本项目编写的模拟日志。开发用的 QEMU、Linux、GCC 和浏览器测试引擎未随任何包分发。
- `bench/baseline/paint-030.zip` 是本项目 0.3.0 的本地库包，仅用于重跑测宽对照。内含本项目及上述数据的许可文件。完整包摘要由 `bench/paint_host.py` 检查。

- `ReadLogs.cjs` 是可选的本地终端示例，包含 MoonBit 运行时代码、MoonetUI 与构建所需的 MoonBit 组件，使用随附的 [Apache-2.0 许可](LICENSE)，另见 [MoonBit 声明](NOTICE-MOONBIT)。上游 [MoonetUI logs、theme 和 frames](https://github.com/moonbitstack/moonetui/tree/0a1f67c535a1b45ed4f5f2655f33d8c3825a9d88/src/examples) 版权归 Leo Cheng 所有（2026）。源码中的 `integration/moonetui/logs.zip` 保留原始文件及许可。阅读模式与命令行入口由本项目单独提供。
