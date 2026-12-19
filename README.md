# MoonReflow

**让不断更新的文本在窗口变窄时仍能读到原来的字。**

MoonReflow 是面向终端应用、日志阅读器和 AI 对话记录的 MoonBit 增量排版库。宿主控制阅读区域，库记住源行和字符位置。用户读历史时，新内容继续写入。切回跟随模式才回到底部。支持中文、组合字符、Emoji、任意分片的 UTF-8 和按需构建的精确滚动目录。

**0.2.0 本地候选版** · Apache-2.0 · 纯 MoonBit 核心 · 无第三方运行依赖 · 还未发布到 Mooncakes。支持等宽文本、行内样式和可选的 SGR 前景色，不接管操作系统终端历史。

## 先看效果

离线包里打开 **ColorLogs.html**，拖动列宽，点选橙色路径，查看同一个样式区间在两行中如何映射回原文。切换逐字符分包，对照整段送入的结果。打开 **MoonReflow.html** 体验阅读锚点、原文命中、可中断建表和百万行历史。两个页面都可断网使用。

从源码构建彩色示例可运行 `python -B tools/colors.py out/local/ColorLogs.html`。它会先打包再用独立模块编译。原始输入留在本机。

拿到离线体验包后双击 `MoonReflow.html`。默认把 48 列改成 36 列，观察同一个 🌘 在普通排版中下移 3 行、在右侧保持原位。也可以自己点选字形，改变列宽，再去阅读器载入本机 UTF-8 文本。数据在本地处理。

请将源码解压到独立目录，避开其他仓库的 Git 忽略目录，防止打包时文件被跳过。已有锁定版 MoonBit、Python 和 Node 时，从源码根目录运行以下命令。

```sh
moon test --target wasm-gc
python -B tools/consumer.py --out work/first-consumer
moon build bridge --target js --release --frozen
node tools/bundle.mjs out/local
node out/local/moonreflow.mjs --help
```

首次准备可参考[验证指南](docs/VERIFICATION.md)。重复运行消费者时换一个空目录。生成的 `out/local/MoonReflow.html` 可离线打开。命令行示例使用仓库内的文本。

```sh
node out/local/moonreflow.mjs --width 48 --height 4 --find MoonReflow README.md
node out/local/moonreflow.mjs --row 3 --json README.md
```

## 在 MoonBit 中使用

在本地工作区引入本模块，添加 `"3518936226-afk/moonreflow" @flow` 到宿主的 `moon.pkg`。完整实例见 [consumer](examples/consumer/main.mbt)，验证脚本会把本地打包产物交给独立模块。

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
}
```

## 选择接入方式

| 任务 | 入口 | 宿主负责 |
|---|---|---|
| 对话、日志、检索结果 | [Viewport](pkg.generated.mbti) | 提供列宽、行数和保留策略 |
| 彩色构建日志 | [ANSI 子包](ansi/pkg.generated.mbti) · [可运行示例](examples/color/main.mbt) | 选择调色板，使用 styled_rows 和 diff_styled |
| 网络或文件分片 | [Decoder](stream/pkg.generated.mbti) | 提交字节，结束时调用 finish |
| 测量字形、自己绘制 | [cells](cells/pkg.generated.mbti) | 按声明的列宽策略绘制 |
| 只重绘发生变化的行 | [OpenSeek 局部接入](integration/openseek/README.md) | 持有上一帧，处理样式 |
| JS、浏览器或 Node | [类型声明](js/index.d.mts) | 从生成目录导入 lib/index.mjs |

不同字体和终端对宽度可能有不同约定。控制字符会在显示文本里替换，读取原文仍会得到原始内容。字形定位有上下文不足和历史淘汰两种例外。详见 [API](docs/API.md)、[支持矩阵](docs/SUPPORT_MATRIX.md) 和 [局限](docs/LIMITATIONS.md)。

## 设计与证据

- [架构及行高证明](docs/ARCHITECTURE.md) · [设计取舍](docs/DESIGN_DECISIONS.md) · [缺陷日志](docs/BUG_JOURNAL.md)
- [如何验证](docs/VERIFICATION.md) · [基准数据](docs/BENCHMARK.md) · [AI 工作与复核](docs/AI_WORKFLOW.md)
- [生态比较](docs/ECOSYSTEM.md) · [路线图](docs/ROADMAP.md) · [参与贡献](CONTRIBUTING.md)
- [演示与答辩](docs/DEMO.md) · [评审证据](docs/CONTEST.md) · [本轮复盘](FINAL_REVIEW.md) · [变更](CHANGELOG.md)

上述开发资料以完整源码包为准。许可证见 [Apache-2.0](LICENSE) 和 [来源说明](THIRD_PARTY_NOTICES.md)。
