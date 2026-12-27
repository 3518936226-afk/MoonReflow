# 接入约定

## 从字节到可见行

1. 对任意分包的 UTF-8 流使用 `@stream.Decoder()`。每包调用 `append_to(v, bytes, max_line_units=...)`，末尾 `finish()` 检查残片。Invalid 指出首次证明非法的字节，Incomplete 报告开头和还缺的字节数，Rejected 指明拒收包的起点。失败包不推进输入位置。BOM 保留。不同数据流不要共用解码器。
2. 已解码文本用 `try_append` 设定单行上限，失败时整包不写入。`append` 只用于已知合法且规模可控的输入。CR、LF、跨包 CRLF 产生硬分行。尾部空行参与保留数量。默认跟随最新内容。
3. `rows()` 取得快照。`line` 是从零开始、不会因淘汰重排的源行号。`[start,end)` 是该源行内的 UTF-16 码元区间。`text` 已展开制表符并处理不可显示内容，`columns` 是格数。`source` 返回原文或 None。请只将显示文本当纯文本绘制。
4. `pin_at(row~,column~)` 从格子固定，`pin(line~,offset~,at~)` 按原文固定。`pin` 接受行尾偏移，非空行会固定到最后一个字素簇，空行可用 0。`at` 是期望屏幕行，前文不足时无法填满上方。尾端固定时允许下方留白。锚点淘汰后，最老的保留行接管定位。`follow()` 回到末尾。
5. `locate(line~,offset~)` 查询可见的原文码元。行尾、空行或屏幕外返回 `None`。返回的 `CellBox` 用 `row`、`column` 和 `columns` 标记屏幕行、起始列和占用格数，`start`、`end` 指原文，`text_start`、`text_end` 指渲染后的 `Row.text`，两个区间均为半开。`hit(row~,column~)` 从可见格子反查 `Anchor`，其 `line`、`offset` 指向原文簇首，`at` 为屏幕行。双格字形两格命中同一簇，零格簇没有可点击的格子，空白填充处返回 `None`。
6. `find` 做单源行内的精确字符串搜索，可跨软换行。`max_lines` 限定扫描的源行数。不自动正规化。`edit` 仅替换一个源行内完整簇的区间，不能插入换行，宿主自行限制编辑长度。失败返回 false。
7. 需要绝对滚动条时分批 `measure(budget=2048)`，直到 true。预算单位是源行。`row_number` 可查询已知前缀，`total_rows` 未就绪时为 None，`seek_row` 失败不改变位置。改宽后重新检查。固定源位置本身不依赖全局目录。

## 从两个屏幕位置取原文

用 `hit` 分别取得两个 `Anchor`，保存它们，按需调用 `v.selected_text(a, b)`。JS 和 TypeScript 对应 `view.selectedText(a, b)`，只用 `line` 和 `offset`。滚动、缩放和追加新行后仍使用最初的两个端点。完整源码中的 `examples/consumer/main.mbt` 展示了从彩色日志中选取原文的用法。

- 两端都包含命中的完整字素。反向选取也按原文顺序输出。行尾偏移等于行长，表示该行的结束位置。两个相同的行尾返回空串。已有坐标可用 `@flow.Anchor(line=0, offset=2)` 构造，不需要改变当前阅读位置。
- 软折行消失，硬行之间统一用 LF。空行、制表符和尾空格保留。ANSI 读取器已移除的样式指令不会还原。原文可能含其他控制字符，宿主应决定复制策略，避免直接送往终端。
- 已淘汰或越界的端点返回 `None`，JS 返回 `null`。JS 参数需为非负 32 位有符号整数，类型或取值范围不符会抛出 `RangeError`。
- 端点指向当前文本。向未结束的行续写组合字符，可能延长最后一个字素。更正文本后请重新选取。该方法一次返回完整字符串，适用于交互式选区。大文件导出建议逐行读取。

## 帧间更新

对按原文顺序生成的两帧调用 `diff(old, next)`。新建长度为 length 的数组，先从旧快照的 `y + shift` 复制可用行，再覆盖 updates。不能原地正向覆盖旧帧。样式变化另行通知渲染器。丢帧后先做完整同步。JS 的每个 `reader()` 独立保存前帧，配合 `applyPatch` 使用。

```js
import {Transcript, applyPatch} from './lib/index.mjs'
const log = new Transcript({width: 24, height: 3, keepLines: 500})
const view = log.reader()
log.append('日志\n看这里 👩🏽‍💻')
let rows = applyPatch([], view.read())
log.pin(1, 1, 1)
log.resize(8, 3)
rows = applyPatch(rows, view.read())
console.log(rows.map(row => row.text))
```

**丢帧不会自动报错。** 每次 `read()` 都会推进这个读取器的基线。漏掉一次更新，下一次补丁可能只改末行，首行文字或颜色会停留在旧值。最好等到实际绘制时再读一次，合并刷新请求即可。若已丢帧，请调用 `view.reset()`，再用 `applyPatch([], view.read())` 完整同步，同时放弃旧队列中的补丁。

必须先读再异步绘制时，离线包里的 `lib/ordered-example.mjs` 提供本地回调示例。导入 `orderedReader`，以 `const q = orderedReader(log.styledReader())` 独占一个新建的读取器。若接手之前读过的读取器，先用 `q.reset()` 显示当前完整帧。每次 `const deliver = q.send()` 取走一个补丁，回调执行 `paint(deliver())`，绘制返回的只读行。普通文本可以改用 `log.reader()`。跳号时立即读取最新画面，旧回调只能返回已同步的行。最后一条消息丢失时没有后续序号可供检查，恢复显示时主动 `paint(q.reset())`。更换视图时取消旧队列。此示例要求同一进程内可访问原读取器，不能跨网络恢复。

CLI 和 API 均从 0 编号。工作台的源行与滚动条从 1 编号。CLI 的退出码 0 表示成功，1 表示位置不存在，2 表示输入、参数或 I/O 错误。`--patches` 按输入块输出 NDJSON，分块方式会影响帧数。

## 精确目录与长行

`measure(budget~)` 继续按已提交的硬行计费。它返回 true 后，第一次查询总高度仍可能同步排版整个活动行。交互应用可改用 `measure_slice(budget=65536)`。每帧调用一次，返回 false 时先交还控制权，再接着调用。相同参数的 JS 方法叫 `measureSlice`。进度用 `measured_lines()` 或 JS `measuredLines`，不含活动尾行。

- 预算须为正数。每扫描一个 UTF-16 码元计一单位，每个空行、缓存命中或经证明复用的行至少计一单位。单次预算恰好为 1 时允许读完一对代理项，防止无法推进。非正数直接返回 false。
- 分批完成前，`total_rows` 返回 None，`seek_row` 失败，只有已验证前缀能查秩。返回 true 表示此刻连活动尾行都已计算。之后改宽、编辑、缓存冲突或追加可能再次产生工作。改用传统 `measure` 会丢弃未完成的游标并恢复传统语义。
- 此预算约束建表期间的布局扫描量。复制、分配、已就绪后的查找、显式取帧及主线程耗时没有硬上界。对不可信输入仍应限制单行长度。

## 按整包提交彩色日志

在 `moon.pkg` 中导入 `"3518936226-afk/moonreflow/ansi"`。选择一种入口，保证一条流独享一个读取器。源位置按去掉受支持 SGR 后的正文计算，原始字节映射由宿主保留。

| 输入 | 调用 | 失败和重试 |
|---|---|---|
| UTF-8 字节 | `let r = @ansi.Reader()`，循环 `r.push_to(v, packet, max_line_units=...)` | 校验 UTF-8，再试算颜色和所有片段。失败后没有任何片段进入历史，原位置、解析状态和字节计数不变 |
| 已解码字符串 | `r.append_to(v, text, max_line_units=...)` | 可续接半条 SGR。上一次字节包留有半个 UTF-8 字符时，须先补全该字符 |
| 文件结束 | `r.finish_to(v, max_line_units=...)` | 检查 UTF-8，把截断的转义串作为原文提交并恢复默认颜色。残余字符也受限，超限可以重试 |
| 宿主已有样式 | `v.try_append_runs(runs, max_line_units=...)` | `Run` 存放 `text` 和 Int32 样式。若其中一段超限，前面各段也不会触发淘汰或改变尾行 |

`max_line_units` 限制每个逻辑硬行的 UTF-16 码元数。`position()` 只统计成功提交的字节，包括尚未组成字符的前缀，直接传字符串不增加计数。`check_utf8()` 只检查截断，不冲刷 SGR。`Rejected(n)` 的 n 是本次调用起始处累计接受的字节数。修正上限或输入后，重送**整个失败包**。无须重送已经成功的包。分开使用 `Decoder` 和 `Parser` 时，提交给视口的事务边界由调用者决定。

`@ansi.palette(fg=1, bold=true)` 返回可选的粗体红色样式。`fg=-1` 代表默认前景，0–255 是调色板索引。数值 1 对应 SGR 31。`Style::id()` 编码成视口的样式 ID，`style_of` 还原合法编码，其他编号可能属于宿主自有空间。不要把索引直接当成 ID。外部包只读字段，不能直接构造非法样式。

支持复位、粗体与取消、八色及高亮前景、默认前景和 `38;5;n`。空参数作复位，参数区至多 64 个码元。未识别、超长或未完成的指令以文字保留，显示时再替换控制码。避免直接输出未处理的 `source`。

## 样式与绘制

- `styled_rows()` 返回可见行。每个 Span 的 `start/end` 指向硬行原文，`text_start/text_end` 指向软行显示串，`column/columns` 表示起始列和格数。字符串区间都左闭右开。空行没有片段。字素内部跨包换色时以首个标量为准。保护边界的 U+200B 归后一个片段，`locate` 只返回字形本身的显示区间。
- `edit` 为实际插入的正文赋予样式，同文本编辑保持原样。只换色用 `restyle`，须传完整字素区间。`diff_styled` 同时检查字形、位置和样式。
- 同一视口上比较 `revision()` 可以判断是否要重新读帧。只比较相等性，不将它视作精确的帧序号。重复固定相同锚点通常保留版本号。锚点所在行被淘汰后，`was_evicted()` 可重复读取。查询本身不清除标记，也不改变版本号。成功固定到保留行（含接管行）、实际滚动到新位置或恢复跟随后，标记清除且版本号前进。固定失败或在顶端继续向上滚动会保留标记。若宿主单独更换调色板，须显式失效。不要依赖序号判断不同视口是否相同。
- 将已绘制的行或色段交给 `fit_paint(text, columns~, render~, max_probes?=256)`。回调根据文本返回宿主对象和实际格宽。同一次调用中应对相同文本给出稳定的宽度，重复短片段可以共享测量。超出 `0..=viewport.width` 的列数直接返回 `None`，不调用宿主。整段吻合只调用一次。
- 总宽不符时按完整字素簇分组，递归检查宽度冲突的组，用等格数的 `?` 替换，再复核拼出的整段。有些局部误差会在组内相抵，需要中间光标位置时请按边界拆开传入。`substituted` 标记发生了降级，源文字与坐标保持不变。
- 每次调用最多测量 `max(0, max_probes) + 3` 次，包含首次、复核与兜底。`max_probes=0` 或负数跳过局部修复。预算不足或复核失败会尝试全段问号，仍不合宽则返回 `None`。宿主应清空该行或提示无法显示，不能继续拼接后续片段。

## JS、TS 和命令行

`Transcript.edit(line,start,end,insert,id)` 遵守构造时的 `maxLineUnits`。计数单位为 UTF-16 码元，一个 😀 占两个。编辑后的源行可以恰好达到上限。超限、缺失行和非字素边界返回 false 并保留原文与样式。覆写 `source()` 生成缩略展示不会改变内部长度判定。

```js
import {Transcript, applyPatch, palette} from './lib/index.mjs'
const log = new Transcript({width: 6, height: 2, ansi: true})
const reader = log.styledReader()
log.append('CI \x1b[3')
log.append('1m错#4\x1b[0m:ok')
log.finish()
const screen = applyPatch([], reader.read())
console.log(screen.map(r => r.text)) // ['CI 错#', '4:ok']
console.log(palette(screen[1].spans[0].style)) // {fg: 1, bold: false}
```

字节入口用 `push(Uint8Array)`，结束用 `finish()`。`frame()` 和 `reader()` 保持纯文本数据格式。`styledFrame()`、`styledReader()` 才带样式区间，字段使用 `textStart` 和 `textEnd`。普通模式允许 `append(text, id)` 指定样式，ANSI 模式由解析器决定。宿主可用 `styleId` 和 `restyle`。

CLI 的 `--ansi` 保留逻辑正文，普通输出仍打印处理后的可见文本。加 `--json` 看色段，或用 `--patches` 逐包输出补丁。EOF 可能还有一个补丁，等到 `end` 记录再结束读取。
