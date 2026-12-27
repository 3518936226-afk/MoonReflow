# 用自己的程序试用 MoonReflow

本地示例需要 MoonBit 1.0.0-rc2+ca74ebe6d 和它配套的 core（moon 0.1.20261207）。请先解压整个目录，在本文件所在目录打开终端。用 `moon version --all` 检查版本。运行以下命令不需要注册账号或发布依赖。

```sh
cd reader
moon run . --target wasm-gc --release --frozen -d
moon test checks --target wasm-gc --frozen -d
```

第一条 MoonBit 命令应输出以下六行，第二条应通过一项测试。

```text
ABC中-Z
held updates=0
中-Z
rank=3, total=10
CI 错# / 4:ok
row0 cols=6, units=5
```

打开 `reader/main.mbt`。第一部分将输入拆成真实字节包，找到并固定“中”，接收更多文字后把窗口缩窄。末尾部分接收两次被截开的彩色日志，先限制行长并验证失败没有改变旧状态，再原包重试。最后用同一对原文坐标反向选取，断言缩窄窗口后仍能取出 `错#4:ok`，其中没有颜色指令和屏幕折行。如果把 `Some("错#4:ok")` 中的编号改成 5，再运行会报告选区不匹配。单独的 `reader/checks/` 检查没有正文的换色包也必须遵守新的行长上限。

## 在自己的模块中安装

在发行包目录外已有的 MoonBit 模块根目录运行 `moon update` 和 `moon add 3518936226-afk/moonreflow@0.4.0`。把 `"3518936226-afk/moonreflow" @flow` 加到使用方的 `moon.pkg` 导入列表。若要直接沿用完整主程序，请对照 `reader/moon.pkg` 也导入 stream 和 ansi 子包。离线工作区无需联网安装。

## 试自己的文本

在 `reader` 子目录先运行 `moon run quick --target wasm-gc --frozen -d`。这个最小程序把“检查”固定在第二个可见行。然后打开 `reader/quick/main.mbt`，把模拟日志、搜索词和宽度改成自己的例子，重复运行。原来的主程序和测试可随时用于对照。

试一下反查。在 `quick/main.mbt` 的 `resize` 后插入以下两行。运行后应打印 `1:6`，表示“检”仍对应原文第 1 行、UTF-16 偏移 6，均从零计。

```moonbit
  guard history.locate(line=pos.line, offset=pos.start) is Some(box) else { abort("off screen") }
  if history.hit(row=box.row, column=box.column) is Some(a) { println("\{a.line}:\{a.offset}") }
```

锚点淘汰后可重复查询 `was_evicted()`，读取不清除标记。要停在接管的最老行，调用 `history.pin(line=history.first_line())` 并检查返回值。要回到末尾，用 `history.follow()`。成功固定、实际移到新位置或恢复跟随后，标记才会清除。

## 带入现有项目

工作区根目录的 `moon.work` 只列出 `lib` 和 `reader`。库代码来自独立的 MoonBit 包，阅读器使用公开 API。接入现有应用时，保留自己的模块名，参考 `reader/moon.mod` 和 `reader/moon.pkg` 声明依赖和包导入，将 `lib` 加到自己的本地工作区。阅读 `lib/docs/API.md`、`lib/docs/LIMITATIONS.md` 和许可文件了解契约与边界。

这个包只包含库和下游样例。完整的差分验证、基准、宿主对照和命令行工具在同版本的完整源码包中。

## 在自己的项目里比较一次

保留现有阅读器，挑一段可公开的日志或自己造一个短样本。先用原组件运行，再用同一份输入和相同窗口尺寸运行 MoonReflow。只替换日志区域，方便随时撤回。请记录第一个实际差异，未完成的项目可以留空。若原组件更合适，记录原因同样有价值。

| 操作 | 原组件 | MoonReflow |
|---|---|---|
| 记下正读的一个词，缩窄窗口再还原，能否看到同一个词 | | |
| 停在历史位置追加两行，屏幕位置是否改变 | | |
| 在中文或 Emoji 内部分包，最终一行是否完整 | | |
| 继续跟随末尾，旧记录被淘汰时是否能察觉 | | |
| 需要改哪些文件，遇到的第一个阻碍是什么 | | |

可选记录包括操作系统、`moon version --all`、后端、从解压到看到自己日志的用时、两周后保留或撤下的原因。此表只在本地填写。分享前移除账号、绝对路径、凭据和私有内容。仅需最短的可公开输入及操作顺序。
