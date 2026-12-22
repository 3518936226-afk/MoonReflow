# logreader · 基于 MoonReflow 0.3.2 的流式日志阅读器

一个独立的 MoonBit 消费模块与 JS 命令行工具，仅依赖 `3518936226-afk/moonreflow@0.3.2`。无需 npm、联网或其他框架，不修改 0.3.2 任何公共接口，也不重写布局器。

它面向实际构建日志解决一个具体问题：**输出仍在追加、窗口变窄、同一错误反复出现时，依然固定在最初选中的那一处原文位置**。

## 目录结构

| 文件 | 作用 | 目标平台 |
|---|---|---|
| `moon.mod` | 模块清单，仅依赖 `3518936226-afk/moonreflow@0.3.2` | 通用 |
| `moon.pkg` | 根包配置，导入 `moonreflow`、`ansi`、`stream` | `js` / `wasm-gc` / `wasm` |
| `logreader.mbt` | 可复用的 `LogReader` 状态机（分块解码、首处锁定、改宽重排、反查、淘汰提示、JSON 与安全 TTY 渲染） | 通用 |
| `options.mbt` | 纯 MoonBit 参数解析 `parse_args`、帮助文本与原始终端键位解码 `decode_keys` | 通用 |
| `logreader_test.mbt` | 黑盒回归测试（分片中文、跨包 SGR、控制字符拦截、重复错误锁定、首次命中分块等价、改宽反查、淘汰、尾随恢复、无匹配、原子拒收） | 通用 |
| `cli/moon.pkg` | JS 可执行入口配置（仅依赖根包 `local/logreader`） | 仅 `js` |
| `cli/main.mbt` | 薄 Node.js 宿主桥接（仅负责参数、stdin/stdout、按 64 KiB 分块读文件、TTY 原始模式与终端尺寸事件） | 仅 `js` |

## 从外部新项目构建与运行

准备一个新目录，只包含解压后的 MoonReflow 0.3.2 库（`lib/`）与本模块（`logreader/`）：

```text
work/
  moon.work
  lib/          # 3518936226-afk/moonreflow@0.3.2 库包
  logreader/    # 本日志阅读器模块
```

新建 `work/moon.work`：

```toml
members = [
  "./lib",
  "./logreader",
]
```

在 `work/logreader/` 下执行测试与构建：

```sh
# 根包独立模块测试（核心与黑盒回归）
moon test . --target js --frozen
moon test . --target wasm-gc --frozen
moon test . --target wasm --frozen

# 构建 JS 后端 CLI（不修改库副本）
moon build cli --target js --release --frozen
```

构建完成后，在 `work/logreader/` 下可直接用 Node.js 执行 `../_build/js/release/build/local/logreader/cli/cli.js`。

## 使用示例

以下命令均假设当前目录为 `work/logreader/`，并已执行上述构建命令。

### 1. 管道接入标准输入（输出单个 JSON）

```sh
# 默认跟随末尾，保留最近 10000 行
printf 'boot\n构建开始\n完成\n' | node ../_build/js/release/build/local/logreader/cli/cli.js --width 80 --height 24 --keep-lines 10000

# 锁定第一次出现的“错误”原文位置，后续重复出现与改宽不偷换目标
printf 'ok\n错误 #1\n错误 #2\n' | node ../_build/js/release/build/local/logreader/cli/cli.js --width 40 --height 12 --find 错误 --json
```

### 2. 读取用户指定的构建日志文件

```sh
# 在交互式终端打开文件（自动进入备用屏幕，响应窗口改宽）
node ../_build/js/release/build/local/logreader/cli/cli.js --find ERROR ./build.log

# 指定窗口与保留上限，强制输出单个可机器核验的 JSON
node ../_build/js/release/build/local/logreader/cli/cli.js --width 36 --height 10 --keep-lines 5000 --find "中文错误" --json ./build.log

# 关闭 SGR 剥离，将 ESC 等控制字符按原文替换为 '?'
node ../_build/js/release/build/local/logreader/cli/cli.js --plain --json ./build.log

# 文件名以 '-' 开头时使用 '--' 分隔选项与路径
node ../_build/js/release/build/local/logreader/cli/cli.js --json -- -build.log
```

## 在同名报错之间返回

用试用包的 compile.txt，执行 `node LogReader.cjs --find 136:24 compile.txt`。读取完成后，状态栏的 L29:40 表示从零计数的第 29 行、UTF-16 偏移 40。缩到 36 列，空格翻页离开，按 m 回到原命中，再按 n 选中后面文字相同的 L36:40。按 q 退出。当前 m 回到的是最近一次选定的匹配。

交互时，宽高参数是上限。正文不会超过实际列数和扣除状态栏后剩余的行数，调整大小时仍保留上限。只有一行时请拉高窗口。JSON 使用指定尺寸，不受终端限制。阅读器保留流中开头的 U+FEFF，文件对照工具由 TextDecoder 消费 UTF-8 BOM，所以请按各自的解码文本解释偏移。

## 常用参数

| 参数 | 默认值 | 说明 |
|---|---|---|
| `-w, --width N` | TTY 列宽或 `80` | 视口列宽（`1..1048576`） |
| `-h, --height N` | TTY 行数-1 或 `24` | 正文可见行数（`1..1048576`）；交互模式底部另留 1 行状态/键位栏 |
| `--keep-lines N` | `10000` | 保留的硬行数上限（含正在接收的活动行，最小 `1`） |
| `--max-line-units N` | `131072` | 单硬行最大 UTF-16 码元数（`1..2147483646`），超限整包原子拒收 |
| `--find TEXT` | 无 | 固定首次字面量匹配（不可为空或含换行） |
| `--plain` | 关闭（默认启用 ANSI SGR） | 禁用 7-bit SGR 解析，改用纯 UTF-8 `@stream.Decoder` |
| `--json` | 非 TTY 时自动开启 | 输出单个 JSON 对象 |
| `--help` | — | 打印帮助 |
| `--version` | — | 打印版本 |

行为约定：

- **文件 + 交互式 TTY（stdin 与 stdout 均为 TTY 且未传 `--json`）**：进入交互阅读器，按 64 KiB 分块流式加载，监听终端 `resize` 事件实时重排，退出或中断时恢复终端（关闭原始模式、显示光标、退出备用屏幕）。
- **管道 / 重定向 / `--json`**：按分块流式读取完毕后，向 stdout 输出单个 JSON 对象。
- **首次命中一致性**：相同的有效字节流无论来自文件、管道还是任意分片边界（包括单块内超过 `keepLines` 行导致首次命中已被淘汰的情形），都会得到一致的首次命中原文坐标、视口锚点与 `match.status`；首次命中一旦被淘汰即报告 `evicted`，不会偷换到后续重复项，也不会在无重复时误报 `not_found`。
- **退出码**：`0` 正常；`1` 在 JSON 模式下指定了 `--find` 但未找到匹配或锁定匹配已被淘汰（此时仍会输出完整 JSON）；`2` 参数错误、非法或截断 UTF-8、单行超限或 I/O 错误。

## 交互模式键位

| 按键 | 操作 |
|---|---|
| `n` | 跳到下一处匹配（若之前目标已被淘汰，则跳到保留历史中最早一处；若无更多匹配则停留在当前位置） |
| `m` | 跳回当前仍保留的锁定匹配 |
| `j` / `↓` | 向下滚动 1 个物理显示行 |
| `k` / `↑` | 向上滚动 1 个物理显示行 |
| `Space` / `PgDn` | 向下翻页（保留 1 行重叠上下文） |
| `b` / `PgUp` | 向上翻页（保留 1 行重叠上下文） |
| `g` / `Home` | 跳到最老保留行并清除淘汰提示 |
| `f` / `G` / `End` | 回到末尾并恢复尾随（清除淘汰提示） |
| `q` / `Q` / `Esc` / `Ctrl-C` | 退出并恢复终端（单独 `Esc` 等待约 200ms 以区分拆包 CSI/SS3 序列，`q`/`Q`/`Ctrl-C` 立即退出） |

## JSON 输出字段

顶层对象：

| 字段 | 类型 | 说明 |
|---|---|---|
| `width` / `height` | number | 当前视口列宽与正文行数 |
| `keepLines` / `maxLineUnits` | number | 生效的保留行数与单行 UTF-16 上限 |
| `ansi` | boolean | 是否启用 SGR 解析 |
| `bytes` | number | 已被解码器接受的累计字节数 |
| `firstLine` / `lastLine` | number | 保留的起始/末尾硬行号（从 `0` 计，不因淘汰重排） |
| `following` | boolean | 是否处于尾随末尾模式 |
| `evicted` | boolean | 当前锚点或锁定匹配是否已被淘汰（重复查询不会清除；需显式导航或 `follow()` 清除） |
| `anchor` | object \| null | 当前视口锚点 `{ line, offset, at }`，尾随模式为 `null` |
| `match` | object | 匹配状态与可回溯原文位置（见下表） |
| `rows` | array | 当前可见物理行数组 |

`match` 字段：

- `status`: `"none"`（未指定 `--find`）/ `"not_found"`（已输入字节流中无匹配）/ `"matched"`（已锁定且仍保留）/ `"evicted"`（曾锁定但已超出 `keepLines` 被淘汰，不会自动偷换到后续重复项）
- `query`: 查找词或 `null`
- `line` / `start` / `end`: 目标所在的 0-based 硬行号及 UTF-16 半开区间 `[start, end)`（`evicted` 时仍保留原坐标便于核验）
- `visible`: 目标首字素当前是否落在屏幕内
- `row` / `column` / `columns`: 可见时的屏幕行、起始列与占用格数，否则为 `null`
- `textStart` / `textEnd`: 可见时目标首字素在对应 `Row.text` 内的 UTF-16 半开区间
- `hit`: 可见时经 `Viewport::hit` 反查得到的 `{ line, offset }`，否则为 `null`
- `message`: 简短状态说明

`rows[i]` 字段：

- `line` / `start` / `end`: 该物理行对应的源硬行号与 UTF-16 半开区间
- `text`: 经制表符展开与控制字符替换后的安全显示文本
- `columns`: 占用格数
- `substituted`: 是否发生了不可显示字符/超宽簇替换
- `spans`（仅 `ansi: true` 时输出）: 样式切片数组 `{ style, fg, bold, start, end, textStart, textEnd, column, columns }`

## 安全与边界取舍

- **零危险能力**：不执行外部命令、不访问网络、不主动写文件、不读取用户未显式指定的路径、不包含遥测或后台常驻进程。
- **终端控制字符隔离**：日志内的 OSC、光标移动、清屏、BEL 等未识别/非 SGR 控制字符不会被作为终端指令执行；显示行统一使用 `Viewport::rows` / `styled_rows` 提供的 `Row.text`（控制符已替换为 `?`）。TTY 模式仅输出本程序依据 `@ansi.style_of` 生成的有限 SGR 序列。错误信息与状态栏也经过 `sanitize_inline` 过滤。
- **分块与有界保留**：文件模式使用 64 KiB 固定缓冲分块读取（非 TTY 同步循环、TTY `createReadStream`），stdin 按事件流分块处理，绝不将整文件读入内存。
- **已知限制**：
  1. 仅解释 MoonReflow `@ansi.Reader` 支持的 7-bit 前景色与粗体 SGR 子集，不实现背景色、真彩色、光标回退或覆写式进度条。
  2. 不实现 `tail -f` 轮询或后台驻留监视文件变化；文件模式读取到 EOF 即结束加载（管道模式在 EOF 前持续接收）。
  3. 末尾换行符按 MoonReflow 约定会生成一个空活动行并计入 `keepLines`。
  4. `--find` 为单硬行内、区分大小写的字面量匹配，不跨硬换行匹配，也不做 Unicode 正规化。
  5. `cli/` 仅支持 JS 后端（Node.js）。本说明不包含任何第三方采用或性能基准数据。

## 回滚方式

本模块完全独立，未改动 `0.3.2` 库或仓库其他文件。如需回滚：

1. 删除 `logreader/` 目录（以及在 `moon.work` 中移除 `"./logreader"` 成员项）。
2. 如已构建临时产物，删除对应 `_build/` 输出即可。

## 复验方法

在 `work/logreader/` 目录下按以下顺序复验：

```sh
# 1. 独立模块测试（含核心 push_bytes 分块等价性与原子拒收回归）
moon test . --target js --frozen
moon test . --target wasm-gc --frozen
moon test . --target wasm --frozen

# 2. 构建 JS CLI
moon build cli --target js --release --frozen

# 3. 验证 26 字节无尾换行输入在单块管道、单块文件、首行后拆包下一致退出 1，
#    且 JSON 均满足 match.status="evicted"、match.line=0、evicted=true
printf 'ERR first\nmid\nx\nERR second' | node ../_build/js/release/build/local/logreader/cli/cli.js --json --keep-lines 3 --find ERR; echo "exit=$?"
printf 'ERR first\nmid\nx\nERR second' > /tmp/lr_case1.log
node ../_build/js/release/build/local/logreader/cli/cli.js --json --keep-lines 3 --find ERR /tmp/lr_case1.log; echo "exit=$?"
(printf 'ERR first\n'; sleep 0.1; printf 'mid\nx\nERR second') | node ../_build/js/release/build/local/logreader/cli/cli.js --json --keep-lines 3 --find ERR; echo "exit=$?"

# 4. 验证带尾换行输入与无重复输入（均应退出 1 且指向第 0 行 evicted，不误报 not_found）
printf 'FAIL #1\nl1\nl2\nFAIL #2\n' | node ../_build/js/release/build/local/logreader/cli/cli.js --json --keep-lines 3 --find FAIL; echo "exit=$?"
printf 'ERR first\nmid\nx\nlast' | node ../_build/js/release/build/local/logreader/cli/cli.js --json --keep-lines 3 --find ERR; echo "exit=$?"
```
