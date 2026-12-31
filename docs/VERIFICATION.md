# 验证与复现

## 0.4.0

当前分支使用 `moonc 1.0.0-rc3+59b6157b9`、`moon 0.1.20261218` 和配套 core。精确版本与各平台文件摘要见 [toolchain.lock.json](../toolchain.lock.json)。首次安装请在干净的源码目录运行 `python -B tools/bootstrap.py --fetch`，然后运行 `python -B tools/verify.py`。脚本会优先使用本地 `work/sdk`。如果需要同时保留旧版 SDK 的复现环境，请使用单独的源码目录，以免旧版下载缓存被当成新输入。

验证会对主模块显式运行 `moon check` 和 `moon build`，然后执行各后端测试。`v0.4.0` 标签及 `evidence/0.4.0` 保留原发布环境下的记录。rc3 更新了四份生成接口的首行注释。复核原版摘要时只对这一行使用 rc2 的固定文本，其余字节仍逐一参与校验。当前接口另由 `moon info` 在隔离目录重新生成并逐文件比较。复跑原始归档请使用对应标签的源码与工具链。当前分支的结果以同一提交的 CI 为准。

[线上测试](https://github.com/3518936226-afk/MoonReflow/actions/workflows/verify.yml)在 Ubuntu x86-64、Windows x64 MSVC 和 macOS Apple Silicon 上使用相同版本的 MoonBit 工具链，分别执行 JS、Wasm、Wasm-GC 和原生测试。Ubuntu 还执行三浏览器、终端、接入和差分验证。查看结果时请核对提交号和对应平台的状态。

使用下方列出的锁定工具和依赖。在源码根目录中运行下列命令，输出目录需为空或不存在。第二条命令仅测试选区故障，第一条的完整验证另有通用故障集。

```sh
python -B tools/verify.py --full --viewer --extra-browser firefox --extra-browser webkit --typecheck --moonetui work/moonetui-cache --out work/check040
python -B tools/mutate.py --selection --out work/check040/selection-mutants.json
node bench/selection.mjs work/check040/kit/lib/index.mjs
```

源码中可用 `python -B tools/audit.py` 复核本版归档，或传入 `--kit` 和 `--archive` 比对离线包目录和库 ZIP。运行 `python -B tools/audit_controls.py` 会在临时副本中逐次改动摘要、测试数量、错误位置等字段，检查 17 种错误能否被识别，覆盖差分事件数、浏览器异常、双宿主结果、接入包摘要与 CI 记录。校验脚本只比对已存记录，最新云端作业仍需按提交号查询。该命令不修改原始记录。

浏览器用测试替身捕获写入剪贴板的参数，不接触真实剪贴板。独立字素对照使用 Node 的 `Intl.Segmenter` 枚举混合样本的全部端点对。

## 0.3.2 历史验证

本节及后文的 0.3.2 校验操作应在对应历史提交运行。

2026-12-20 本地候选版。[主报告](../evidence/0.3.2/report.json) 记录 Windows x64 的 52 个步骤，包含运行环境、阶段退出码、计时与产物摘要。另有 [同一库包的 Linux Native 运行](../evidence/0.3.2/linux-native.txt)。两套结果来自同一台电脑，不属于远程 CI 或第三方背书。

## 公开发行版

GitHub Actions 在分支推送和拉取请求时执行 Ubuntu 与 Windows MSVC 验证。[按提交查看结果](https://github.com/3518936226-afk/MoonReflow/actions/workflows/verify.yml)。公开版另含 LogReader 0.1.2 和行内位置回访测试。公开版源码来自本地历史的首次公开推送，此前提交的时间不代表公开时间。

`tools/audit.py` 核对 2026-12-20 的历史记录。它先检查公开仓库地址，再还原当时未含该字段的清单，核对历史源码散列。该批记录包含 52 个阶段和 11 项控件测试。公开版多了一项控件测试。历史库 ZIP 与公开版的 README、发行记录及清单不同，二者校验值不能混用。请在 GitHub Releases 查公开版校验值。要重新编译当前库，可在完整源码根目录执行 `python -B tools/consumer.py`。

## 选择一条路径

| 你手里有什么 | 怎么做 |
|---|---|
| 只有离线演示 | 有 Node.js 的终端可运行 `node ReadLogs.cjs`，或直接打开 `MoonReflow.html` 或 `TerminalReplay.html`，按 [现场路线](DEMO.md) 试用 |
| 只想试用 MoonBit | 解压 starter 包后在 `reader` 内运行 `moon run quick --target wasm-gc --frozen -d`，再运行 `moon run . --target wasm-gc --release --frozen -d`。保留同级的 `lib` 和根目录的 `moon.work` |
| 完整源码和 Python | 在源码根目录运行 `python -B tools/audit.py`。只读核对当前库源码摘要、变异、终端记录和原始计时。可另传 `--kit` 和 `--archive` 检查解压后的离线目录和库 ZIP |
| 完整源码和锁定的编译环境 | 下方快速检查编译实际代码。完整套件还会运行独立模型、宿主组件和浏览器 |

请将源码解压到独立目录。在另一个仓库忽略的子目录中运行 `moon package` 可能退出成功但生成空包。`tools/consumer.py` 会显式拒绝，参见 [打包复验](BUG_JOURNAL.md#packaging)。重复执行时换一个空的输出路径，避免混入以前构建的文件。

## 快速检查

需要锁定的 MoonBit 工具链、Python 3.12+、Node 22+。已配置 MOON_HOME 时直接从源码根目录运行。也可给 `verify.py` 传入 `--sdk`，指向包含 bin 的 SDK 根目录。命令本身不下载依赖。

```sh
moon test --target wasm-gc --frozen
python -B tools/verify.py --out work/first
python -B tools/starter.py --out work/first-starter.zip --check
```

`work/first/` 里有报告、逐阶段日志、打包的 JS、CLI、主阅读器和单独编译的下游消费者。`--check` 另将生成的 starter 解压到含中文和空格的路径，验证最小程序、完整消费者和超限回归。`moon package --frozen` 可以独立生成纯库 ZIP。

## Windows x64 完整复现

已有 SDK 与 core 下载缓存时，可以先运行 `python -B tools/bootstrap.py --check-only` 校验，再用 `python -B tools/bootstrap.py --dest work/sdk-local` 在一个新目录安装。验证时指定同一个 `--sdk work/sdk-local`。若 Windows 没有返回处理器名称，报告中的 `arch` 取自运行 Python 的平台标识，代表所测运行环境。见 [安装故障复验](BUG_JOURNAL.md)。

原机使用 PowerShell 7、Python 3.14.4、Node 24.20.0（含 npm）和 MinGW GCC 15.2.0。首次使用 `-Prepare` 联网将 [锁定的 SDK 和 core](../toolchain.lock.json)、参考库、浏览器、TypeScript、[可选宿主依赖及 xterm.js](../integration/moonetui/lock.json) 安装在项目 work 目录。后续去掉 `-Prepare`。多次完整运行会生成不同目录，注意预留磁盘。

```powershell
./scripts/review.ps1 -Prepare -Full -Viewer -WebKit -MoonetUI -Typecheck -Exact -Bench -Native mingw
```

也可以在准备好这些工具后使用直接命令。`--moonetui` 接受前一步下载并校验的缓存路径。本轮在独立缓存目录完成。`--viewer` 负责主界面和调色示例，和 `--moonetui` 同用才运行真实终端页面的浏览器测试。`--extra-browser` 可重复。Windows 的 [Firefox 复测](../evidence/0.3.2/failures/firefox.txt) 在创建浏览上下文时退出。页面尚未加载，不计入通过项。

```sh
python -B tools/verify.py --sdk work/sdk --exact --full --native mingw --typecheck --viewer --extra-browser webkit --bench --moonetui work/moonetui-cache --out work/release
```

- `--full` 加入 Native、OpenSeek、历史失败重放、独立样式模型、6 组普通差分、人工变异和缩小版基准。另加 `--bench` 执行完整样本。`--exact` 额外匹配 Python 和 Node 补丁版本。
- [Windows 同步 Native](../tools/native_windows.py) 使用官方生成的代码和同步运行时，未编译需要 MSVC 的事件及线程路径。可在配置 MSVC 的开发环境选择 `--native stock`。`--native skip` 会明确跳过。
- 0.3.2 的 [公开运行记录](https://github.com/3518936226-afk/MoonReflow/actions/runs/51001764602)覆盖 Ubuntu 和 Windows MSVC。本文后续的 141 项数据来自发布前的本地验证。

## Linux x86_64

[本机记录](../evidence/0.3.2/linux-native.json) 使用 QEMU 11.2.0 的 TCG 模拟、Debian 13.8 所选文件、Linux 6.12.117、GCC 14.2 和未改动的 MoonBit SDK 与 core。客户机以 RAM 文件系统启动，无共享盘和网络。传入库 ZIP 解压文件、源消费者、[两组宿主输入摘要](../evidence/0.3.2/linux-inputs.json) 对应的源文件和同一份测试脚本。本机用此方法检验代码，不用模拟器耗时作性能依据。镜像和系统二进制没有放入发行包。

在普通 Linux 上用同版工具链可分别重跑。以下默认从全新目录开始。若已有 SDK 可按本机方式设置 MOON_HOME 并跳过引导步骤。`--fetch` 需要网络。第一个消费者命令会从模块 ZIP 创建独立工作区，`--native` 会在三个后端之外运行原版 Native。

```sh
python -B tools/bootstrap.py --fetch
export MOON_HOME="$PWD/work/sdk"
export PATH="$MOON_HOME/bin:$PATH"
moon test --target native --frozen -d
python -B tools/consumer.py --native --out work/native
python -B tools/moonetui.py --fetch
python -B tools/openseek.py --out work/hosts/openseek
python -B tools/moonetui.py --out work/hosts/moonetui
sh scripts/native-hosts.sh work/hosts
```

在 Linux 里，库本身 141 项通过，消费者输出逐行与 `expected.txt` 一致，下游降限测试通过。OpenSeek 19 项，MoonetUI 11 项，另跑 1 项上游日志用例，Native 与 JS 的 13 帧输入记录逐字节相等。OpenSeek 固定依赖含弃用语法与过长源码段的警告。首次把上游警告当错误会导致 [构建失败](../evidence/0.3.0/failures/native-upstream-warnings.txt)。按与 Wasm 相同的开关保留其诊断后重跑，未修改依赖。MoonetUI 的 moonbase 另有实验性 SIMD 依赖提示。

## 检查了什么

| 检查 | 实际结果 | 适用边界 |
|---|---|---|
| 编译与公开面 | Windows 的 JS、Wasm-GC、Wasm、同步原生各 141 项。另做格式、公开接口与 1,114,112 码点的属性检查 | 同一组断言在多后端重跑不能相加当独立输入 |
| [Unicode 17 断点](https://www.unicode.org/Public/17.0.0/ucd/auxiliary/GraphemeBreakTest.txt) 和 [Emoji](../evidence/0.3.2/emoji.txt) | 766 个官方断点样本与 3,944 个完全限定序列 | 两格是本库的显示策略 |
| [严格 UTF-8](../evidence/0.3.2/utf8.json) | 143,615 项对比 | 对照 Node TextDecoder 的 fatal 与 ignoreBOM 模式，含所有标量分批输入、65,536 对字节各两种分片和 12,000 个随机输入 |
| [行高证明](../evidence/0.3.2/certificates.json) | 17,521 种宽度串，420,504 次秩查询，3,072 次逆查 | 有限穷举，和 [数学条件](ARCHITECTURE.md) 配合使用 |
| [跨页环](../evidence/0.3.2/ring.json) | 保留 129、130、257 行，缓存 1 或 17 行。54 轮编辑、追加和旋转，59,608 次排名、49,288 次逆查，60 组热行续写 | 逐源行从头排版，和缓存目录做对照。共享基础折行逻辑 |
| [暂停](../evidence/0.3.2/slices.json) 及 [绘制](../evidence/0.3.2/paint.json) | 25,757 次分片调用，4,420 次恢复跳转。另有 12,000 组显示与反查输入 | 包含缓存冲突、UTF-16、颜色和原文坐标往返 |
| [打包消费者](../evidence/0.3.2/consumer/result.json) 和 [文档示例](../evidence/0.3.2/snippets/result.json) | 同一个 84 文件库 ZIP，外部合法读通过，非法构造与记录展开均被编译器拒绝。README、API 和 CLI 片段实际执行 | 本地导入，未通过包管理器发布 |
| [JS](../evidence/0.3.2/js-api.txt)、[CLI](../evidence/0.3.2/cli.txt) 和类型检查 | 11 + 7 项通过，TypeScript strict 通过 | 使用打包后的公开入口。[版本一致性](../tools/release_labels.py) 另核对三个页面、库注释及命令行输出 |
| [OpenSeek](../integration/openseek/README.md) 和 [MoonetUI](../examples/moonetui/README.md) | OpenSeek 的 19 项测试含 697 组局部纯文本对照。MoonetUI 每个后端通过 11 项组件测试和 1 项上游测试。 [13 帧](../evidence/0.3.2/moonetui/xterm.json) 另交 xterm.js 重放 | 局部代码、真实组件和 Headless 驱动。没有外部采用 |
| [Chromium](../evidence/0.3.2/browser/report.json) 和 [WebKit](../evidence/0.3.2/browser-webkit/report.json) | 主界面 9 组检查，另在 8 种宽度验证回放与人为改坏的记录，0 个页面错误、0 次外部请求 | 触摸视口模拟，未测移动真机。独立 [颜色示例](../evidence/0.3.2/palette/report.json) 在 Chromium 单独运行 |

## 外部参考和反例

[样式模型](../tools/style_oracle.py) 从原始字节开始，解码 UTF-8，维护稠密逐字符样式，独立排版和选取视窗，核对打包后 JS 库返回的帧和差分读者。种子 20261219，[1,000 条序列各 105 步](../evidence/0.3.2/styled.json)。其中 65,321 帧在固定阅读位置，14,730 帧经历淘汰，5,045 次非法输入，16,725 次超限。类别可以重叠。与下面的普通模型分开计数。

[Python 参考模型](../tools/oracle.py) 每步从保留原文完整重建，与 [JS 驱动](../tools/probe.mjs) 执行的编译产物比较。参考分簇用 regex 2026.12.10，宽度用 wcwidth 0.9.6。参考宽度表是 Unicode 18，使用共享字符集，并明确为单个区域指示符指定一格。该模型可独立检查定位、截断、改宽和目录状态，不能据此宣称所有 Unicode 字符的终端行为相同。

| 场景 | 种子 | 序列 × 步数 |
|---|---:|---:|
| 历史及更正 | 20261218 | 2500 × 120 |
| 滚动与保留 | 38839 | 1200 × 160 |
| 长行投影 | 71314 | 120 × 42 |
| 全局目录 | 130062 | 800 × 120 |
| 不完整目录 | 88883 | 400 × 110 |
| 换种子复核 | 64911 | 330 × 105 |

合计 671,690 个操作步骤。失败时记录输入、预期和实际，尝试删除多余操作，缩减有预算限制，不保证全局最短。先运行一次快速检查生成 JS bridge，再单独重放已保存的历史失败。

```sh
python -B tools/oracle.py --replay evidence/bugs/partial.json --out work/check-replay.json
python -B tools/oracle.py --profile partial --seed 88883 --cases 400 --steps 110 --out work/check-partial.json
python -B tools/mutate.py --out work/check-mutation.json
```

[0.3.0 的首轮变异记录](../evidence/0.3.0/failures/mutation-initial.json) 有一处无法编译和一个存活变异。修复测试缺口后，[40 个变异](../evidence/0.3.2/mutation.json) 均能编译且有实际失败，原始与恢复控制组都通过。M40 在临时副本中让失败的 `pin` 清掉淘汰标记。[补断言前后](../evidence/0.3.2/failures/eviction-mutation.txt)，同一个变异从 141 个测试全部通过变为其中一个失败。恢复实现后 141 个全部通过。这是人工构造的缺陷，真实开发中发生的问题详见 [缺陷记录](BUG_JOURNAL.md)。

[核对工具](../tools/audit.py) 用标准库重新计算三份改宽基线、两个版本的交互计时、九组 OpenSeek 实验和两版宿主测宽实验的 288 条原始样本。它还能检查证据内部是否一致，不能鉴定记录来源，也不能代替在另一台机器实际运行。请用 [支持矩阵](SUPPORT_MATRIX.md) 区分本地通过、未验证和未实现。

## 验证交付的回调、编辑和终端程序

以下是主流程之外的复验。在完成上面的完整构建后执行。分发包也可将 `work/release/kit` 换成离线目录。

```sh
node evidence/0.3.2/callbacks.mjs work/release/kit/lib
node evidence/0.3.2/edit-reference.mjs work/release/kit/lib/index.mjs
node work/release/kit/ReadLogs.cjs
```

- [回调排列](../evidence/0.3.2/callbacks.json) 枚举五个回调的部分和完整顺序，覆盖两种颜色模式及两种滚动策略，合计 1,304 组、19,568 次状态核对。覆盖范围限于同一进程中仍能请求完整帧的读取器。
- [编辑对照](../evidence/0.3.2/edit-reference.txt) 用 Node 的 `Intl.Segmenter` 列出有限词表的字素边界，直接按 UTF-16 单位拼出预期行。两种调用方共接受 2,504 次、拒绝 17,656 次，另验 24 个参数与流错误。这里不主张独立实现了整个 Unicode 算法。
- [终端实测](../evidence/0.3.2/moonetui/conpty.json) 使用 Windows ConPTY、pywinpty 3.1.2、Node 和 xterm.js 6.0.0。原版用原 `screen.root`，加阅读器后多一行快捷键提示。终端为 10 行，按记录内的 sequence 依次调整列数并输入按键。每次缩放响应光标位置查询，读取当前可见的列。最终程序与先前通过的 15 帧逐格相同。对照为 5 帧，文字一致不代表物理字形或颜色相同。CI 配置安排了组件、Headless 回放与非交互启动。Windows 伪终端这次仅在本地执行。
- [真实组件的测量](BENCHMARK.md) 另用 `python -B bench/widget.py work/release --out work/widget-paint.json`。它需要有两个宿主的构建目录。与 CLI 试读使用同一份本机编译日志，只记录摘要和指标。可选结果存在时，审计对照日志、组件源码和库 ZIP 摘要。

## 复现旧版的三项评审发现

使用 [0.3.0 和 0.3.2 对照脚本](../tools/compare_hosts.py) 需要两份可信的本地构建目录。在各自版本中用同一套工具链完成上面的完整验证，均带上 `--moonetui`。在 0.3.2 源码根目录执行下列命令，按实际位置替换两份验证目录。

```sh
python -B tools/compare_hosts.py ../MoonReflow-0.3.0/work/release work/release --out work/pair.json
```

脚本复制两个已准备好的宿主工作区，在临时副本中测量一次百万列渲染，向组件送入超大尺寸和无需处理的按键，再运行 [宿主拒绝占位符实验](../tools/host_rejection.py)。旧版要出现指定失败，新版要消除它们，编译错误和未执行的测试都不算复现。双版本对照单独运行，不计入 52 步单版本验证。查看 [同一组输入的输出](../evidence/0.3.2/paired.json)。

当前版也可以直接执行 `python -B tools/host_rejection.py work/release`。它把适配器的测量结果对 `ok` 以外的字符串人为增加一列，覆盖问号也不合宽的分支。宿主上游代码保持原状。该测试是人工故障注入，不能说明固定版本的两个终端实际会将问号测错。

## 只给入门包，能否处理锚点淘汰？

一次独立 AI 试用仅提供入门材料和公开接口。试用程序首次就能在改宽后从原文定位至屏幕，再从屏幕反查并确认原文，随后触发旧行淘汰、恢复跟随。试用者的解释却把 `was_evicted()` 理解成读一次就清除。为此修订了 [入门说明](../examples/consumer/START_HERE.md) 和 [API 文档](API.md)。没有改动状态机。

复现时解压 0.3.2 入门包，在其中的 `reader` 下新建 `pilot` 目录。复制 `quick/moon.pkg` 到其中，再将 [带复读断言的程序](../evidence/0.3.2/consumer/pilot.mbt.in) 保存为 `pilot/main.mbt`。在 `reader` 下分别执行 `moon run pilot --frozen --target js`、`moon run pilot --frozen --target wasm` 和 `moon run pilot --frozen --target wasm-gc`。三次都应看到 `reads=true,true unchanged=true` 及 `after follow=false`。[本机记录](../evidence/0.3.2/consumer/pilot.json) 中的 `repeat` 对应这份可复现源码，`pilot` 仅保留初次程序输出。这能检验接入说明，不能证明外部采用。

## 验收阅读器最终显示的位置

完整源码下先准备完整的 MoonetUI 依赖，按顺序在新目录运行。

```sh
python -B tools/moonetui.py --fetch
python -B tools/moonetui.py --out work/host-check
python -B tools/pilot.py --out work/pilot
node tools/reader_tty.mjs work/host-check/xterm.mjs work/pilot/trial
```

[终端测试](../tools/reader_tty.mjs) 模拟 Node 的 TTY 输入事件和尺寸，用实际编译日志和 LogReader 程序生成控制序列。随后 xterm.js 还原最终屏幕，核对第二行文字、反显格、状态栏坐标、翻页离开、返回、跳到下一个重复位置以及退出恢复。它不接管用户终端。仅在历史字节中查找报错字符串的测试会漏掉已经滚出屏幕的情况。

[控件接入回归](../examples/moonetui/checks/revisit_test.mbt) 直接按源地址验证追加和改宽后回翻的结果。上方命令会运行它。完整 Native 复现步骤也会运行新增控件用例。以往发布记录里的测试数量仍对应各自版本。

GitHub Actions 的每个 run 步骤使用独立 shell。调用 scripts/native-hosts.sh 前要显式设置 MOON_HOME 和 PATH，指向安装脚本生成的 work/sdk。本地手工执行时使用上文同一环境。避免机器上其他版本的 moon 遮住依赖问题。

## 用真实构建记录试读

[试读脚本](../tools/build_log.mjs) 消费完整验证生成的 OpenSeek 编译输出。开启 `--ansi`，在 80、27、13、7、40 列下比较 CLI 文件和标准输入，用 ASCII 切片独立计算每行应该出现的摘要文字、源范围和格数。把相同字节交给分发的 JS 库，以 1、7、97 字节为一包推进，每次应用局部补丁并对照全帧，最后固定同一行并依次改宽。

```sh
node tools/build_log.mjs work/release work/log-trial.json
```

[本轮记录](../evidence/0.3.2/build-log.json) 的 3,442 字节日志里，测试摘要在源行 56（从零计）。三种分包共检查 3,988 次补丁。文件与管道是两种输入方式。补丁和全帧共享排版器，这部分属于内部一致性检查。测试由本项目开发者在本机执行。路径长度、警告和工具链差异会改变字节数和行号，不用本文的绝对数字做通过条件。交付只含聚合记录，不附带本机编译原文。

## 单独检验原版 RichLog 的可行替代方案

准备好上文的 MoonetUI 缓存后，执行 `python -B tools/richlog.py --cache work/moonetui-cache --out work/richlog.json`。工具在独立工作区装入固定上游模块和 [仅依赖 MoonetUI 的小程序](../examples/richlog/moon.mod)。检查自身格式后才加入上游模块。对照直接用 `Widget.render_line`，不经过 MoonReflow 和终端驱动。与两套完整 App 的相交步骤可比对可见文本。重写前后不比较 VT 字节数。仓库中的 [记录](../evidence/0.3.2/richlog.json) 由 `tools/audit.py` 重算并交叉检查。

## 验证记录本身的负例

运行 `python -B tools/audit_controls.py`。工具在临时目录复制证据，逐个改动 16 处已知字段或字节，要求每次都被拒绝。每次改动后恢复原文，末尾再次核对未改动记录。覆盖项包括上游组件、编译日志、两轮计时、终端字节、版本及原生退出码。[本轮拒绝原因](../evidence/0.3.2/audit-controls.json) 可供比对。这只能发现选定的不一致，不能鉴定记录的产生者。测试在源码构建流程之外单独执行。
