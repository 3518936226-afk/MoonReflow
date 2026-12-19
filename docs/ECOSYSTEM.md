# 为什么选择流式阅读

## 问题出现在哪里

开发者在 AI 工具里回看上一段输出、在构建日志里对照错误、在 TUI 里收窄侧栏时，会遇到同一个选择。保存屏幕行序号很简单，但前面的文字一旦换行，旧序号指向了另一段内容。每次全量重算又会让长记录变慢。

[Codex 的长记录性能反馈](https://github.com/openai/codex/issues/21945)、[滚动跳动记录](https://github.com/openai/codex/issues/22936)、[全屏模式讨论](https://github.com/openai/codex/discussions/49129) 和 [pi 的中文界面反馈](https://github.com/earendil-works/pi/issues/1982) 提供问题线索。其状态、根因和本项目不必相同，已修复的案例也可用于设计回归。没有把这些用户计为 MoonReflow 用户。

## 查重方法与边界

2026-12-19 北京时间读取 [Mooncakes Git 索引](https://mooncakes.io/git/index) 的 `b303432a88aae87433e03fcb8309f7daa28d07f7`。每个 .index 从末尾取第一条没有 yanked 标志的记录，按 name 合并。在 4,449 个模块中，名称或描述命中 4 个，另主动纳入已知相邻模块，合并去重后 12 个。[查询脚本](../tools/registry.py) 和 [版本、反向依赖快照](../evidence/ecosystem/registry-03.json) 分别保留检索方法和结果。

```sh
git clone --no-checkout https://mooncakes.io/git/index work/registry
python -B tools/registry.py --repo work/registry --out work/registry-snapshot.json
```

若上游已改写历史而无法检出该对象，记录具体错误并用 `--commit HEAD` 另存新快照。这里只统计所选版本直接声明的 deps，不代表下载量、传递使用量或实际活跃用户。未收录源代码、不同拼写和应用内实现都可能被漏掉。

| 相邻实现 | 已有能力 | 接入判断 |
|---|---|---|
| [displaytext](https://github.com/moonbit-community/displaytext) 0.1.7 | 字形和显示格边界。快照显示 moonbit-community/tui、moonbitlang/openseek_tui 直接依赖它 | 单行测量优先考虑已有库。需要可恢复的历史视口时再评估 MoonReflow |
| [OpenSeek](https://github.com/moonbitlang/openseek/tree/9b5f058a1642527a545d9e676281800f63c2ddab/openseek_tui/tui) 及其 Doc、Surface | 已能排版、显示并处理终端交互，行为明显重叠 | 本地接入同一 Surface，保留宿主样式。只覆盖应用自管视口，[原生滚动历史](https://github.com/moonbitlang/openseek/blob/9b5f058a1642527a545d9e676281800f63c2ddab/openseek_tui/tui/internal/viewport/README.md) 仍由原方案处理 |
| [moonetui](https://github.com/moonbitstack/moonetui) 0.6.1、[tui.mbt](https://github.com/mizchi/tui.mbt) 0.10.3 | 组件、布局、交互、绘制 | [MoonetUI 适配](../examples/moonetui/README.md) 已接入公开 Widget 与 App。mizchi/tui 未实测 |
| [MoUI](https://github.com/wzzc-dev/MoUI) 的 moui_terminal 0.11.2、[moon_cosmic](https://github.com/moonbit-community/moon_cosmic) 0.3.10 | 终端模型及更通用的文字整形能力 | 局部重叠。需要 VT、字体和像素布局的项目应考虑完整模型 |
| [xterm.js 缓冲重排](https://raw.githubusercontent.com/xtermjs/xterm.js/master/src/common/buffer/BufferReflow.ts)、[Ratatui Paragraph](https://docs.rs/ratatui/latest/ratatui/widgets/struct.Paragraph.html) | 前者处理终端缓冲区的扩缩，后者提供段落换行和滚动偏移 | 展示了不同层次的解法。没有做跨语言速度排名 |

实际新增能力是把分片解码、原文锚点、可见行反查、保留上限、按预算生成的全局目录和可回放行补丁放到同一份 MoonBit 状态里。通过目录重算的反例、保留边界和独立消费者检验组合行为。没有证据证明整个生态此前从未出现过相似功能。

## 在真实组件里能看到什么

给 MoonetUI 0.6.1 的 `RichLog(min_width=1, wrap=true)` 写入 `abcdefghijkl`，初始宽度 12，再把同一窗口改成 4 列、3 行。原组件显示 `abcd` 和两行空白。换成 ReflowLog 后，后两行分别显示 `efgh` 和 `ijkl`。两者缩窄时各写出 56 字节。两组对比都使用纯文本。另一个彩色用例固定 g 后追加，终端输出为 0 字节，保留 g 再换色的输出为 44 字节。可查看 [实际终端输出](../evidence/0.3.2/moonetui/js.ndjson) 和 [独立 xterm.js 解读](../evidence/0.3.2/moonetui/xterm.json)。

**原组件也能得到三行。** 另建了[单独的上游示例](../examples/richlog/main.mbt)，工作区不包含 MoonReflow。缩窄后恢复 12 列，完整文字重新出现。若调用方保留原文，清空 RichLog 并在 4 列重新写入，三行显示与 ReflowLog 相同。再放宽到 12 列，仍是窄时的三行。清空并按 12 列重写才能在这条操作路径上合回一行。三个后端的 [六步记录](../evidence/0.3.2/richlog.json) 相同。

区别在于谁负责保存内容与重新折行。只要求固定宽度或已经自行维护显示缓冲区的应用可以继续使用 RichLog。需要跨宽度回看并锚定源位置时，ReflowLog 能省下调用方重建并恢复位置的工作。这个对照没有测出用时优势，也没有发现原组件丢失了原文。

这个现象说明写入时排版和保留输入以供重排有不同的行为。它不能推出原组件在其他配置下也会截断，不能代表所有 TUI。适配只需更换组件、保存视口并在输入完成后请求重绘。宿主仍负责焦点、存储与超限处理。OpenSeek 的 Surface 属于内部接口，跟随上游的维护成本更高。两种宿主都通过各自的测量函数复核文字占格。保留 MoonReflow 自身的 Unicode 政策，是为了支持跨包状态、源坐标和增量处理。两套数据的更新成本和分歧仍需跟踪。

## 哪些经验值得复用

- 参照 [MoUI](https://github.com/wzzc-dev/MoUI) 的平台边界，核心只返回可绘制行和位置，文件、时钟和终端归宿主。
- 参照 [FrontierLab](https://github.com/shop1111/FrontierLab) 的可复现反例思路，保留失败轨迹、缩减、复放与有意注入的缺陷。
- 参照 [tokenizers-moonbit](https://github.com/howtomakeaname/tokenizers-moonbit) 对参考实现和后端的重视，分别记录官方向量、外部程序和本库策略。兼容性各自列出边界。

## 采用门槛

第一候选是有历史回看的 MoonBit 对话客户端。只追加一行、宽度固定、只看最后一屏时，手写滚动方案更快。需要回看、搜索、改宽和正确处理跨包字符时，消费者可以复用一个 Viewport、一个 Decoder 和按需的差分读取器。宿主仍要决定保留、渲染、样式失效和文件权限。

[OpenSeek 局部集成](../integration/openseek/README.md) 和 MoonetUI 应用回放均为本地验证，真实上游采用、独立开发者安装时长、减少多少维护成本均未知。首轮外部验证建议记录开始到首屏的时间、适配代码、最难懂的接口、一个真实故障是否复现以及两周后是否继续保留依赖。外部联系与公开提交须经项目所有者授权。

## 从组件对照走到一个可操作的上游示例

固定 [MoonetUI 0.6.1 的 logs 示例](https://github.com/moonbitstack/moonetui/tree/0a1f67c535a1b45ed4f5f2655f33d8c3825a9d88/src/examples/logs)。保留生成的 200 条记录与原组件的筛选、光标和选择状态。36 列时原列表保留时间和级别，但看不到第 200 条的耗时。按 Enter 切入 [局部适配](../examples/moonetui/README.md)，可读到 240ms，返回后继续操作原列表。[伪终端记录](../evidence/0.3.2/moonetui/conpty.json) 可比对原程序和本地版本。这个入口适合希望同时保留表格密度和完整消息的应用。只看摘要或现有详情页已足够时，直接保留原组件即可。没有修改上游仓库，也没有据此认定真实采用。
