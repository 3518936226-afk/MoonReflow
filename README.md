# MoonReflow

**日志还在滚，窗口改了宽度，你刚读到的字仍在眼前。**

MoonReflow 是给终端应用、日志阅读器和对话界面用的 MoonBit 库。把阅读位置固定到源行和字素，继续接收新内容，改宽后仍能找到同一个字。读完历史再回到最新一行。宿主拥有文本区域和绘制时机。

**0.4.0** · Apache-2.0 · 核心无第三方运行依赖

**试试选区**　在本版离线阅读器中点“选取原文”，依次点选首字和末字。缩窄窗口或追加记录后再点“复制选区”，自动折行会合并，原文的换行仍然保留。MoonBit 用 `Viewport::selected_text`，JS 用 `selectedText`。[选区约定](docs/API.md#从两个屏幕位置取原文)

[Mooncakes](https://mooncakes.io/docs/3518936226-afk/moonreflow) · [GitHub](https://github.com/3518936226-afk/MoonReflow) · [自动化测试](https://github.com/3518936226-afk/MoonReflow/actions/workflows/verify.yml) · [下载与发布记录](https://github.com/3518936226-afk/MoonReflow/releases)

## 从源码验证

在仓库根目录运行下面的命令。当前源码和 CI 使用 [MoonBit 工具链](https://www.moonbitlang.com/download) 的 `moonc 1.0.0-rc3+59b6157b9` 与配套 core。`moon version --all` 可同时查看编译器及包管理器版本。

```sh
moon check --frozen -d
moon build --frozen -d
moon test --frozen -d
```

默认后端为 Wasm-GC。下文的[独立示例](#先跑一个真实消费者)会从打包产物运行实际调用方。

## 在 MoonBit 项目中安装

在使用它的模块根目录安装。0.4.0 新增原文选区，已使用 0.3.2 的项目也需更新依赖。

```sh
moon update
moon add 3518936226-afk/moonreflow@0.4.0
```

在使用它的 `moon.pkg` 的 `import` 列表中加入 `"3518936226-afk/moonreflow" @flow`。下面的[完整示例](#先跑一个真实消费者)展示固定阅读位置、追加、改宽和反向选取。只想试用阅读器时，可从 [GitHub Releases](https://github.com/3518936226-afk/MoonReflow/releases/tag/v0.4.0) 下载 `MoonReflow-0.4.0-offline.zip`。解压后双击 `MoonReflow.html`，或在解压目录中运行 `node pilot/LogReader.cjs --find 136:24 compile.txt`。

## 一分钟体验

离线包中打开 `MoonReflow.html`。先看 48 列缩到 36 列时的 🌘，左边按屏幕行保留位置，标记下移 3 行，右边按源位置保留，标记留在原行。点选另一个字再拖动滑块，两边都由同一引擎绘制。

在“日志阅读器”中试试 **导入彩色日志**，查找一段跨行的中文，缩窄窗口后点“追加一行”。也可用内置百万行样本跳到第 500,000 行，建好索引后拉动滚动条。文件留在本机，更正只在内存生效。独立的 `ColorLogs.html` 展示同一条彩色记录按不同边界分包再合并的结果。

安装了 Node.js 22 或更新版本时，在离线包目录运行 `node ReadLogs.cjs`。把终端缩到 36 列，最后一条消息只剩 `job 8412`。按 Enter 查看完整时间、级别和消息，能读到 `sent in 240ms`。按 Esc 返回，拉宽窗口，输入 `/8412` 并按 Enter 筛选。方向键选择记录，Enter 再次展开。按 q 退出。这里使用上游 MoonetUI 示例生成的 200 条记录。

在离线包中打开 `TerminalReplay.html`，浏览器会把相同测试下两种组件实际发出的终端字节交给独立的 xterm.js。先切换 12 列与 4 列比较，再检查固定阅读位置时的追加、换色和淘汰。

在本版 `ReadLogs.cjs` 中输入 `/8412`，按 Enter 确认筛选，再按 `c` 查看当前匹配前后各最多 10 条原始记录。按 Esc 回到原筛选和选中项。

## 先跑一个真实消费者

已有锁定版 MoonBit、Python 和 Node 时，从完整源码根目录运行。请解压到独立目录，其他仓库的 Git 忽略规则可能影响打包。首次准备见源码中的 `docs/VERIFICATION.md`。

```sh
moon test --target wasm-gc --frozen
python -B tools/consumer.py --out work/first-consumer
```

第二条命令先打包，再在独立的 `moon.work` 编译 `examples/consumer`。示例把“错”的三个字节拆成两包，检查超限退回后能原包重试。三个后端都应打印 `CI 错# / 4:ok`。再次运行请换一个空目录，或省略 `--out`。

**只有库 ZIP 时**，在同一目录下将库解压成 `lib/`，把自己的模块放在 `reader/`。新建 `moon.work` 写入 `members = ["./lib", "./reader"]`。在调用方 `moon.mod` 的 `import` 中加入 `"3518936226-afk/moonreflow@0.4.0"`，在 `moon.pkg` 的 `import` 中加入 `"3518936226-afk/moonreflow" @flow`。在 `reader/` 下运行 `moon run . --target wasm-gc --frozen`。

```moonbit
fn main {
  let v = @flow.Viewport(width=8, height=3, keep_lines=4096)
  v.append("start\nABC中-Z\nrow 2")
  guard v.find("中-Z") is Some(hit) else { abort("missing") }
  if !v.pin(line=hit.line, offset=hit.start, at=1) { abort("pin") }
  let before = v.rows()
  v.append("\nrow 3\nrow 4")
  println(@flow.diff(before, v.rows()).updates.length()) // 0
  v.resize(width=4, height=3)
  println(v.rows()[1].text) // 中-Z
  // 搜索结果的 end 不含末尾。选区的两个端点都包含所在字素。
  let first = @flow.Anchor(line=hit.line, offset=hit.start)
  let last = @flow.Anchor(line=hit.line, offset=hit.end - 1)
  if v.selected_text(last, first) != Some("中-Z") { abort("selection") }
}
```

## 按需求接入

| 任务 | 使用的入口 | 宿主负责 |
|---|---|---|
| 浏览历史、搜字、恢复阅读位置 | [Viewport](pkg.generated.mbti) | 指定列宽、可见行数、保留上限和锚点 |
| 接收任意分包的 UTF-8 | [Decoder](stream/pkg.generated.mbti) | 处理拒收，在文件结尾检查截断 |
| 接收带色日志 | [Reader](ansi/pkg.generated.mbti) | 每条输入流一个读取器，用 `styled_rows` 切片，用 `diff_styled` 更新 |
| 自行绘制 | [cells](cells/pkg.generated.mbti) 和 `fit_paint` | 用宿主实际测宽，冲突时限次修复 |
| 真实终端组件 | 源码中的 `examples/moonetui`、`integration/openseek` | 交给宿主复用组件或转换 Surface |
| 浏览器、JS、TypeScript、CLI | 完整包的 `lib/index.mjs`、`lib/index.d.mts`、`moonreflow.mjs` | 选择普通或 ANSI 输入，维护各自的读者 |

从完整源码生成无运行依赖的 JS 工具和离线页面。以下 CLI 命令也可在离线包内去掉 `out/local/` 前缀运行。

```sh
moon build bridge --target js --release --frozen
node tools/bundle.mjs out/local
python -B tools/colors.py out/local/ColorLogs.html
node out/local/moonreflow.mjs --ansi --width 60 --height 4 --find 观测点 out/local/sample.ansi
node out/local/moonreflow.mjs --ansi --json out/local/sample.ansi
```

## 使用边界和验证

等宽终端的显示策略因宿主而异。库处理软换行和部分 SGR 前景色与粗体，不解释光标移动、清屏或覆写命令。CR、LF、CRLF 是硬换行。位置采用从零开始的硬行号和 UTF-16 偏移。旧行被淘汰后可能失去锚点。原文可能含控制符，请绘制处理过的行。

[API 约定](docs/API.md) · [架构与行高证明](docs/ARCHITECTURE.md) · [已知限制](docs/LIMITATIONS.md) · [变更](CHANGELOG.md) · [来源与许可](THIRD_PARTY_NOTICES.md)

完整源码另含可重跑的 `tools/verify.py`、`docs/BENCHMARK.md`、`docs/BUG_JOURNAL.md`、`docs/ECOSYSTEM.md`、`docs/DEMO.md`、`CONTRIBUTING.md`、`FINAL_REVIEW.md` 与 `evidence/0.4.0/`。两套宿主均为本项目维护的接入验证，尚无可核验的第三方采用。各次提交的远端结果见 [GitHub Actions](https://github.com/3518936226-afk/MoonReflow/actions)。
