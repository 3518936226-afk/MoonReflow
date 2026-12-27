# Defects discovered during development

## 0.4.0 · Selection preview and archive checks

In the browser reader, the layout replaced direction controls with placeholders while the copy preview kept the original marks. On commit `3fc25c6`, a selection spanning an emoji, a tab, ordinary controls, U+200F, U+202E and U+2069 reached the preview with three invisible marks still present. The browser now replaces the same control characters as the layout, preserving the tab and the hard line break. The MoonBit source selection still returns the original text. The viewer suite also simulates a denied clipboard write and checks focus and full selection for manual copying.

A disposable report with a plain event total one below the sum of its runs previously passed the 0.4.0 audit. The audit now reconciles the counts and reads the host, browser, pilot and CI records. Run `python -B tools/audit_controls.py` to replay the 17 negative controls. Offline record checks do not query GitHub.

## 0.4.0 candidate — source coordinates across the package boundary

The first JS bridge tried to create an `@flow.Anchor` with a record literal.
MoonBit rejected that code with 4036 and 4033 because clients can read the
record but cannot construct it directly. The public constructor now takes a
line and UTF-16 offset without scrolling. Retention and offsets are checked
when extracting the selected text. The bridge build, TypeScript checks and
the packaged consumer cover this boundary. The older `compile.txt` fixture
used to test duplicate locations concerns the separate `Match` type.

## R1 • Width leaked from the provisional last cluster

* Source before the fix: local commit `4e277bb`. An independent review proposed a counterexample. The original tests checked only visible text.
* At width 2 append `a✈`, read, then append U+FE0F and read again. The visible rows were correct. The widths were [2, 2], expected [1, 2]. A flag produced [3, 2] for `ab🇨🇳` at width 3. Both single-pass and incremental layout used the same accumulator, so comparing those two paths alone could not expose this.
* When a cluster moves across a break, restore the previous row's width before pushing the provisional last row. Check exact row text **and** measured columns in `regression_test.mbt`.
* [Before](../evidence/bugs/vs16-before.log) and [after](../evidence/bugs/vs16-after.log). These are real development failures, separate from the mutation campaign.

## R2 • Modifiers on narrow emoji bases

The official [Emoji 17](https://www.unicode.org/Public/17.0.0/emoji/emoji-test.txt) list supplies fully-qualified sequences. We chose a two-cell terminal policy. Unicode itself does not prescribe that width. All 3,944 sequences formed one cluster on the first run, but 45 occupied one cell under our original rule. A modifier such as U+1F3FD can request emoji on a normally narrow hand. Account for the modifier before suppressing other Extend values. Preserve the halfwidth voiced marks U+FF9E and U+FF9F as cells as well. See the [original run](../evidence/bugs/emoji-before.json) and [confirmed result](../evidence/bugs/emoji-after.json).

## R3 • Direction marks and spacing after substitution

A direct test found that three out of twelve Bidi_Control values reached the displayed row. Expand the visible replacement rule to U+061C, U+200E and U+200F. A separate test with ESC and U+093E measured two columns although rendering the substituted row measured one. Standalone GCB SpacingMark no longer adds a cell in this profile. The original source stays accessible to callers, who must treat it as untrusted. The [before](../evidence/bugs/bidi-before.log) and [after](../evidence/bugs/bidi-after.log) logs cover these regressions. In the before log invisible direction controls are escaped for inspection.

## R4 • A foreign interface must specify absence

On seed 20261218, the first cross-language trace disagreed. Four deletion trials reduced it to asking for source line zero on an empty document. MoonBit's `Json(Option[String])` yielded an array containing an empty string. The JS contract needs a string for an empty but available line and null for a missing line. An explicit match now serializes that distinction. [Original and reduced traces](../evidence/bugs/source-before.json) · [Replay](../evidence/bugs/source-after.json). Run `python -B tools/oracle.py --replay evidence/bugs/source-before.json --out work/replay.json` after building the JS bridge.

## R5 • Stale wrapped rows outlived retention

With keep_lines=1, cache_lines=512, and a one-cell window, the first line of 8,192 CJK characters occupied 8,192 row slots. After a newline the source was inaccessible but the index stayed alive. A new diagnostic counts cached rows and made this measurable. On retention changes, evict old IDs from the affected slots, visiting at most the smaller of the evicted range and the slot count. Check the ID before clearing so a modulo collision cannot remove a newer entry. [Failing observation](../evidence/bugs/eviction-before.log) · [Restored bound](../evidence/bugs/eviction-after.log). This measures logical entries, not immediate reclamation by the host GC.

## R6 • A pin at end of text followed the next message fragment

Width 3, height 1, append `abc`, then pin line zero at UTF-16 offset 3. Appending `d` showed only the new letter. The old rule saved a one-past-the-end offset. The revised public rule saves the last cluster start on a nonempty line, so the previous text remains visible. [Before](../evidence/bugs/eol-before.log) · [After](../evidence/bugs/eol-after.log). We updated the independent model's placement rule for the new documented semantics. The earlier 54,000-frame result belongs to the previous contract.

## R7 • An edit between CR and LF was swallowed into the next line

After `a\r`, insert `b` on line 1 and append `\nc`. The pending CR flag collapsed two breaks across the real edit. A direct regression and the external model both found the issue. On seed 20261218 with 120 operations, 705 complete traces passed before the failure. An 83-trial deletion pass retained six events ([replay trace](../evidence/bugs/interrupted-cr.json)). It preserves the field that mismatched rather than guaranteeing a globally shortest trace. The three-event unit case is clearer. A changing edit to the active line now clears the flag. Rejected edits and no-ops leave it alone. [Unit failure](../evidence/bugs/cr-before.log) · [Unit recovery](../evidence/bugs/cr-after.log) · [Differential replay](../evidence/bugs/interrupted-cr-fixed.json).

## R8 • Invalid JavaScript inputs bypassed the MoonBit type contract

An independent audit exercised the generated JavaScript module directly. Sending the two unpaired surrogate halves of 😀 as separate strings, with a frame in between, left the cached end offset at 1 while the joined source occupied 2 UTF-16 units. In another case, appending `abc\ndef` at width 2, measuring the index and editing line `NaN` modified line zero. The next frame contained five rows but the directory still reported four.

The bridge now rejects non-scalar strings, invalid byte buffer types, non-integer positions and out-of-range coordinates before mutating the engine. Split encoded bytes belong in the strict UTF-8 stream. The JavaScript tests call the ABI directly, so an outer wrapper cannot mask a future regression. Opaque objects remain trusted and must come from the same module instance. [Before](../evidence/bugs/foreign-before.log) · [After](../evidence/bugs/foreign-after.log) · [Reproduce](../tools/foreign.mjs).

## R9 • Consecutive resizes displaced the useful projection

Use two 1,024-unit lines with two-cell glyphs, height 128 and widths 90 through 86. The original tie rule let each line evict the other, leading to ten scans. A slightly longer line ending with a tab had the same effect because it could evict the current table before it was known to be ineligible. We now keep the resident on a tie, remember intrinsic ineligibility, and require a previously scanned candidate before displacing a live table. The two tests each need seven scans. [Before](../evidence/bugs/tie-before.log) · [After](../evidence/bugs/tie-after.log). Only one table is kept per viewport.

## R10 • A single-line index incorrectly remained ready after resize

A width change invalidates global coordinates until the caller invokes `measure`. While adding the fit optimization, a one-line viewport falsely satisfied the readiness check because the first invalid line equaled the active line. The partial-index oracle stopped after eight complete traces and reduced the next one in 20 trials to a measurement, resize, and attempted seek. The seek returned true and moved the reader out of live mode.

The directory now has a distinct invalid state. Even a zero-budget measurement can revalidate an empty committed prefix. The prior cache data is only a source of proofs. [Original trace and reduction](../evidence/bugs/partial.json) · [Replay](../evidence/bugs/partial-fixed.json) · [Failing test](../evidence/bugs/partial-before.log) · [Passing test](../evidence/bugs/partial-after.log). The first version of the optimization and its performance limitations remain in the development record.

## R11 · 百万行任务的取消按钮错过点击

整体验收在浏览器阶段失败。页面已显示取消按钮，但在点击投递前工作已经完成。相同的真实指针流程运行 10 次有 6 次错过取消。记录见 [修复前](../evidence/browser/cancel-original.log)。

原实现从 requestAnimationFrame 的回调直接继续下一批工作，下一批可能抢在绘制及输入事件之前。现将批次目标从 18 ms 缩到 8 ms，在绘制回调后另起任务继续，并为后台页保留计时器回退。8 ms 是检查点目标，超长单条记录仍可能超过它。

[修复后 20 次](../evidence/browser/cancel-paint.log) 都在可取消期间收到点击，旧文档保持不变。[浏览器回归](../tools/viewer.py) 先实际点击取消三次，再跑完百万行并核对首尾。这验证了原机上的交互，极快的任务仍可能早于用户完成点击。

<a id="packaging"></a>
## R12 · 外层仓库忽略目录中的空包

发行复验把 `git archive` 解压到父仓库忽略的 work 子目录，路径还包含中文和空格。JS、Wasm-GC、Wasm 测试通过。锁定版 `moon package --frozen` 返回成功，但 ZIP 的条目数为 0。消费者在导入之前拦截，缺失项包含 moon.mod、根包和 cells。

同一路径、同一份源码，仅在这份一次性的测试副本中初始化独立 Git 边界，再次打包得到 72 个条目。因此无需移除中文、空格或修改外层配置。这里记录的是工具链与目录环境的组合行为，未修改 MoonBit SDK。验收程序继续拒绝空包，现在还会直接提示检查父级忽略规则。普通用户可直接解压到独立目录。

## R13 · 控制符替换改变相邻字素边界

旧版源串 ESC 加肤色修饰符显示为两格，行几何却报告三格。R3 对间距标记的处理未覆盖同类输入。现在仅在交界会合并时插入显示用 U+200B，并同步反查与样式区间。见 [失败](../evidence/bugs/independent-red.txt)、[最小用例](../review_test.mbt) 及 [随机覆盖](../evidence/0.2.0/paint.json)。等宽断言只针对本库的宽度策略。

## R14 · 行尾更正后追加导致跳读

宽度 2 时在 abcd 行末定位，删除 cd 再追加 ef，旧版首行变成 ef。现在将受编辑影响的坐标映射到新字素起点，非空行尾回退到末簇。对国旗重新配对也有回归。验证区间用流式扫描，不再分配全部断点数组。长行编辑仍可能线性扫描与复制。

## R15 · 就绪目录未用于相对滚动

50 万行向上滚 20 万行，旧版直接读取 work() 的差值是 199,492 次布局。就绪时改用秩查询与逆查，未就绪时保留原语义。单元测试要求相同目标及不超过四次构建。[交互基准](../evidence/0.2.0/interactive.json) 在操作前后还会取帧，预热和计数范围与单元测试不同。

## R16 · 切开 UTF-16 代理对的测试丢失了回形针

[首次运行](../evidence/bugs/ansi-split-red.txt) 逐码元切出两个不完整的字符串。现在对合法字符串枚举标量边界，对四字节 UTF-8 字符和 SGR 控制串使用真实的分片解码路径。两套测试都断言字符及颜色。

## R17 · 工具也需要负例

CLI 原先将版本断言写死为 0.1.0，发布检查现在直接比对 moon.mod。初版 M22 删除了对局部变量的引用，编译器因未使用变量拒绝编译，本轮被判为工具错误。改用仍引用偏移但把后缀位置错误裁到编辑起点的变体，要求已编译的插入定位测试真正失败。

## R18 · 相同的占格规则在真实 Surface 上失配

将 U+0600 放在 ESC 之前，前后使用不同的样式。替换 ESC 时，布局器为阻止两个字素错误合并加入 U+200B。此时 MoonReflow 期望 1 格，OpenSeek 的 displaytext 量出了 2 格。[原始探针](../evidence/0.3.0/failures/host-width.txt) 中 `MR 1 2 2` 对应这行，后面的断言报告还剩一个不一致的输入。此前怀疑的 ESC 后接肤色修饰符、制表符后接间距符在这版宿主上都没有失败。

[绘制适配](../paint_host.mbt) 现在回调宿主实际的测量函数，只在显示时逐簇回退，必要时整段回退。两个宿主都记录受影响的片段数量，原文保持不变。总格数一致仍不保证物理终端每个位置都相同。

## R19 · 接收方改动旧帧会破坏下一帧

在 OpenSeek 上画出 abcd，取走第一个 Surface 的 spans 数组并清空，再从相同视口请求下一帧。旧实现把空字符串当作可复用内容。[原始断言](../evidence/0.3.0/failures/surface-owner.txt) 显示 18 项中有 1 项失败。现在缓存和交付对象各自持有数组。[回归用例](../integration/openseek/rich_test.mbt.in) 还检查只移动光标时不必重建彩色行。

## R20 · 跨包解码器的测试漏掉一个状态

[首次变异](../evidence/0.3.0/failures/mutation-initial.json) 中 M35 把解码器复制后的最小续字节改回 128，原来 132 项测试全部通过。通常的完整字符往返无法覆盖这个错误。新增 [E0、ED、F0、F4 边界测试](../stream/copy_test.mbt)，复制半个字符后分别尝试首个非法和相邻合法字节，并检查原件与副本不会互相污染。M35 是故意注入的错误，暴露了测试缺口。原版解码器没有重现这项错误。

同一轮的 M33 去掉唯一的 snapshot 调用，因未使用函数而编译失败。把注入条件限制为非结束包，保留结束分支的引用后，测试真正观察到拒收包泄漏颜色。[结果](../evidence/0.3.0/mutation.json) 区分无法编译、存活及实际检出。

## R21 · 改宽实验的计时口径

早期交互对照未单列进程首次执行，缓存和视口高度只有一组。另一次试验发现首轮读取总行数会触发尾部布局，若把它计入下一次改宽，就会把旧工作的成本归到新宽度。现在在改宽前完成并检查首轮总行数，另列首次执行，交叉测量 24 和 5,000 行视口、8 和 512 行缓存。详见 [基准](BENCHMARK.md)。这是测量修正，不能将旧版与新版表格直接拼接比较。

## R22 · 窄屏只测一个引擎会漏掉溢出

320 像素宽的 WebKit 视口曾量出 336 像素内容宽。收紧搜索区控件的最小宽度，重新检查阅读、查找和宽度控制。离线终端回放也分别以 320 到 1,366 像素的八种宽度验证。[WebKit 主界面](../evidence/0.3.0/browser-webkit/report.json) 与 [回放](../evidence/0.3.0/terminal-webkit/report.json) 均来自 Playwright 环境，不能当作 Safari 真机验证。

## R23 · 未接收的按键也能改动阅读位置

0.3.0 的 MoonetUI 组件收到输入时先同步尺寸，之后才检查键名。给 5 × 2 的视口送入 10 × 3 上的 Left，组件返回未处理，却已经改变 `revision`。另一次把高度设为 2,000,000 并按 PageUp，组件还会消费按键并请求重绘。现在先检查焦点、修饰键、尺寸和事件类型，再同步视口。

[未修复时的三项失败](../evidence/0.3.1/failures/input-red.txt) 包含额外两条独立探针，[合并后同一组测试](../evidence/0.3.1/failures/input-green.txt) 9 项通过。常规组件测试共 7 项。额外探针在 [双版本脚本](../tools/compare_hosts.py) 中保留，不重复计入套件。

## R24 · 测量一次百万列可能调用宿主上百万次

`"a" × 524287 + "·" + "b" × 524287`，将间隔号按两格排版，用窄宿主测量。0.3.0 的输出正确，却触发了 1,048,577 次回调。[相同输入](../evidence/0.3.1/paired.json) 在 0.3.1 上得到逐字相同的结果，只调用 38 次。修复采用分组复查和调用次数上限，不再保留整行的断点数组。

第一版限次实现在 `"A·" × 1365` 上用光预算，导致所有字母不可见。[失败断言](../evidence/0.3.1/failures/dense-red.txt) 与 [当时的短跑记录](../evidence/0.3.1/failures/dense-before-memo.json) 中的 `local=false` 都指向这个问题。现在仅在一次调用中复用短片段的结果，保留全部字母。输入分散且预算不足时仍可退到全段占位。[完整样本](BENCHMARK.md) 另列时间，不能用调用数的倍数推断加速倍数。

## R25 · 宿主连占位符也拒绝时的中断

这是一项人工故障注入。令宿主对 `ok` 以外的片段多报一格，旧版两个适配器在 `Option::unwrap` 处中断。[摘录](../evidence/0.3.1/failures/host-excerpts.txt) 仅保留错误位置和运行结果，去掉机器路径和临时目录编号。修复后，已有片段不再继续输出，只有本行空白，下一行仍显示 `ok`，原文和缓存可继续使用。见 [注入工具](../tools/host_rejection.py) 和 [实测结果](../evidence/0.3.1/host-rejection.json)。

## R26 · 离线录像字幕和页面版本不同

检查录像时看到字幕显示 0.3.1 而阅读器页眉仍为 0.3.0。查看 JS 分发文件也发现旧版注释。新的 [版本检查](../tools/release_labels.py) 在这份中间产物上分别指出两处不一致。现在主页面、JS 库注释、两个独立页面以及字幕均从 `moon.mod` 取得版本号，录制前读回可见文字。交付时还检查命令行的帮助和版本输出。[首次失败](../evidence/0.3.1/failures/labels-red.txt) 与 [修复后检查](../evidence/0.3.1/release-labels.txt) 分开保留。

## R27 · 到达滚动边界后仍要求重绘

跟随末行时依次送入 Down、End 和向下滚轮。相同位置的 [旧结果](../evidence/0.3.2/failures/widget-before-js.txt) 请求三次重绘，调色回调累计四次。[修正后](../evidence/0.3.2/failures/widget-after-js.txt) 仍消费事件，零次重绘，调色回调只在首次绘制调用一次。重复 Home 不再推进相同的锚点。尺寸变化、调色规则失效和淘汰确认分别保留。探针临时增加一项用例，计数与常规组件套件有别。

## R28 · OpenSeek 超宽时的光标越界

视口最大宽度是 1,048,576。传入 1,048,577 时，[三个渲染入口](../evidence/0.3.2/failures/open-before.txt) 最末光标列为 1,048,576，超出了从零开始的可用范围。宽度 2,000,000 时也能复现。现在三个入口共用同一宽度限制，[重测](../evidence/0.3.2/failures/open-green-edge.txt) 的末列均为 1,048,575。零、负数和普通宽度行为保持原样。这里额外插入了一个观测用例，常规套件有 19 项。

## R29 · JS 用预览代替原文判断行长

继承 `Transcript`，让 `source()` 只返回首字符。设 `maxLineUnits=3`，追加 `abc` 后在偏移 0 插入 X。0.3.1 [返回 true 并写入 Xabc](../evidence/0.3.2/failures/edit-limit-red.txt)。新版本只在行长增长时查询引擎内的实际长度。[拒绝且保留 abc](../evidence/0.3.2/failures/edit-trim-limit.txt)。回归覆盖恰好达到上限、代理对、缩短、已淘汰或缺失行和未结束字节流。开放尾行可能拼接，见 [基准](BENCHMARK.md)。

## R30 · Windows 没有返回处理器名称时误拒工具链

在本机的精简进程环境中，`platform.machine()` 返回空字符串，Python 平台为 `win-amd64`，Node 报告 `x64`。旧版 `python -B tools/bootstrap.py --check-only` 在校验缓存前就要求手动安装，验证报告也缺架构。现在安装与报告共用一次判断。Windows 在处理器名称为空时读取 Python 平台，不把未知平台默认当成 x64。

[前后命令及八个模拟输入](../evidence/0.3.2/failures/bootstrap.json) 记录原错误、两个缓存文件校验结果与实际识别值。模拟输入不算平台实测。实机另在新目录解压同一份锁定 SDK 和 core，构建后重新运行验证流程。此处没有测试远程下载。

## 仍能复现的显示限制

对 MoonetUI 选择宽中点策略，将 `id-0·` 到 `id-307·` 连成一段，宽度恰为 2,354 列时仅中点变成两个问号。增加 `id-308·` 并调至 2,362 列，该段耗尽探测预算，编号也被占位字符覆盖。这个相邻例子描述指定语料、宽度和版本，不能推导出一般阈值。原文保留。默认策略下，软连字符 U+00AD 被替换为零格，问号数量不变。诊断应同时看 `fallback_spans()` 和实际显示。
