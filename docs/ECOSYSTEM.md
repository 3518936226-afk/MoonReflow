# 为什么选择流式阅读

## 问题出现在哪里

开发者在 AI 工具里回看上一段输出、在构建日志里对照错误、在 TUI 里收窄侧栏时，会遇到同一个选择。保存屏幕行序号很简单，但前面的文字一旦换行，旧序号指向了另一段内容。每次全量重算又会让长记录变慢。

[Codex 的长记录性能反馈](https://github.com/openai/codex/issues/21945)、[滚动跳动记录](https://github.com/openai/codex/issues/22936)、[全屏模式讨论](https://github.com/openai/codex/discussions/49129) 和 [pi 的中文界面反馈](https://github.com/earendil-works/pi/issues/1982) 提供问题线索。其状态、根因和本项目不必相同，已修复的案例也可用于设计回归。没有把这些用户计为 MoonReflow 用户。

## 用自己的日志决定要不要换组件

[可执行的逐行对照](../examples/moonetui/pilot/README.md)把一条指定记录置于五行视口的首行，追加同文记录，再把宽度从 80 改到 36、20，最后恢复 80。RichLog 可以保留原文、改宽后重写并按记录编号恢复位置。ReflowLog 通过一次原文固定保持位置。对照同时查看只保留旧滚动位置的预期偏移。这里只核对目标记录的开头，记录号从 1 起算。换行策略、样式和词内位置仍可能不同。

使用完整源码和既有工具链时，在项目根目录按顺序运行。已备好缓存可跳过首行。两个消费模块使用同一份核心包，LogReader 不会引入 MoonetUI。

```sh
python -B tools/moonetui.py --fetch --widget-only
python -B tools/pilot.py --out work/pilot
node work/pilot/trial/compare.mjs work/pilot/trial/compile.txt 29
node work/pilot/trial/compare.mjs --json work/pilot/trial/history.txt 50
python -B bench/pilot.py work/pilot
```

最后一条是可选的独立测量。它从同一组原始记录开始，计入构建、应用折行策略、选中记录和画出五行的成本。先预热 12 次，各方案轮流先运行，保留 60 次单次采样，输出中位数与第 95 百分位数。只测 Node 进程内的 JS 组件，未计入终端显示、文件读取和启动。内存另测。缓存方案预先创建三份不同宽度的组件，首屏包含这笔成本。详情见 [测量脚本](../bench/moonetui/measure.mjs) 和 [实测数据](../evidence/ecosystem/pilot.json)。

[编译日志](../examples/moonetui/pilot/compile.txt)来自 LogReader 开发期的一次真实编译失败，移除 32 行末尾的空格，保留全部 221 行。选择第 29 条，追加两条模拟输入。固定宽度只追加时两边都无需重交旧记录。改宽三次的完整重写路径向 RichLog 再传入 669 条记录，ReflowLog 无需重交。这是特定宿主策略的调用量，组件内部都要做工作。

[历史样本](../examples/moonetui/pilot/history.txt)是截至 `97cc586` 的 98 条本地提交标题，由 `git log --reverse --format=%s 97cc586` 生成。命令行对照同样会模拟追加两行。独立计时保持历史静止，适合判断预缓存的成本。若宽度少且数据固定，重用已有控件可以省下切换时间。以上都是本地复验，尚无外部开发者接入或留用的凭证。

以下为 Windows x64、Node.js 24.20.0、MoonBit JS release 的一次本机重建。数值为微秒，分别列出 p50 / p95。三次连续改宽合计为一个样本。程序没有把耗时快慢设为 CI 验收条件。

| 任务和操作 | RichLog 完整重写 | ReflowLog 固定原文 | RichLog 只画可见行 | RichLog 预建三份 |
|---|---:|---:|---:|---:|
| 动态编译输出，首屏 | 2179.2 / 3463.1 | 116.0 / 253.2 | 13.7 / 41.2 | — |
| 动态编译输出，固定宽度追加两条 | 8.1 / 15.4 | 13.7 / 55.8 | 2.4 / 7.2 | — |
| 动态编译输出，改宽三次 | 9522.5 / 12111.5 | 54.0 / 102.3 | 26.4 / 79.2 | — |
| 静态提交历史，首屏 | 181.4 / 374.6 | 73.0 / 127.1 | 9.1 / 30.2 | 865.5 / 1466.8 |
| 静态提交历史，改宽三次 | 882.9 / 1510.3 | 24.2 / 70.6 | 17.7 / 43.8 | 3.6 / 10.0 |

**只展示已知记录及其后几行时，优先用轻量方案。** 宿主维护记录数组和目标编号，从选中记录开始写到至少五行就停。改宽时重新填这几行，固定宽度且当前窗口已满时追加只入原数组。计时之外核对每帧五行与完整重写逐字相同，两个任务的改宽都更省时。该对照不支持向前翻页、自动保持行内字素或反查任意屏幕位置。[可直接参考的 MoonBit 代码](../bench/moonetui/cost.mbt.in)中看 `visible` 与 `append_visible`。两种 RichLog 策略都按同样的上游换行规则工作。

**数据静止且宽度固定为少数几档时，可以用内存换切换时间。** 预建 80、36、20 列分别保留 150、286、502 行，共 938 行。只画可见行时这三种宽度分别保留 6、6、5 行。五行视口可能多留一行，因为最后一条原始记录会完整折行。

```sh
node --expose-gc --max-old-space-size=224 work/pilot/timing/retained.mjs
```

[保留堆估计](../evidence/ecosystem/pilot-heap.json)与耗时分开运行。共享同一份 98 条标题，每组从 16 份视图增加到 48 份，分别回收后以 V8 `heapUsed` 的差除以 32，轮换次序取 7 轮中位数。每份逻辑视图约保留 87.2 KiB（单个 80 列 RichLog）、483.0 KiB（三个宽度的 RichLog）、10.7 KiB（ReflowLog）和 4.1 KiB（只画可见行的 80 列 RichLog）。这是特定引擎中的增量估计。原文已共享，未测进程峰值和长期内存上界。

**需要向前翻、定位到行内字符或把绘制位置映回原文时，再考虑 ReflowLog。** 完整重写的成本包括重新传入历史和通过控件事件恢复滚动。它只代表一种可行宿主实现。两份真实输入都未证明普遍加速，组件计时也没有测用户端到端任务用时。

## 先试回看，再考虑替换

在上面构建出的 work/pilot/trial 中运行 `node LogReader.cjs --find 136:24 compile.txt`。两条不同报错指向相同的文件位置。缩窄到 36 列，空格向下翻页，按 m 回到原来的 L29:40。按 n 才前往 L36:40。一个简单的字符串重新搜索并不能证明回到了同一条。

[MoonetUI 接入测试](../examples/moonetui/checks/revisit_test.mbt) 把同一个源位置分两次写入，先固定第一处的行内地址，再追加重复位置。它在四个尺寸阶段分别检查画面、翻走和回翻后的原文坐标。此例复用编译诊断中的位置文本，周围的短行用于控制翻页。完整文件则由终端测试读取。

请在自己的面板里保留原有事件循环，先记录现有做法完成一次回看的耗时。只替换视图，再核对改宽、返回和重复记录。若只显示五行或者接入成本更高，可继续用原控件。要撤回时切回旧视图，在相同宽度用宿主保存的原始记录重建。仅凭本地示例不能确认对方会长期采用。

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
