# 接入约定

## 从字节到可见行

1. 对任意分包的 UTF-8 流使用 `@stream.Decoder()`。每包调用 `append_to(v, bytes, max_line_units=...)`，末尾 `finish()` 检查残片。Invalid 指出首次证明非法的字节，Incomplete 报告开头和还缺的字节数，Rejected 指明拒收包的起点。失败包不推进输入位置。BOM 保留。不同数据流不要共用解码器。
2. 已解码文本用 `try_append` 设定单行上限，失败时整包不写入。`append` 只用于已知合法且规模可控的输入。CR、LF、跨包 CRLF 产生硬分行。尾部空行参与保留数量。默认跟随最新内容。
3. `rows()` 取得快照。`line` 是从零开始、不会因淘汰重排的源行号。`[start,end)` 是该源行内的 UTF-16 码元区间。`text` 已展开制表符并处理不可显示内容，`columns` 是格数。`source` 返回原文或 None。请只将显示文本当纯文本绘制。
4. `pin_at(row~,column~)` 从格子固定，或 `pin(line~,offset~,at~)` 按原文固定。`hit` 和 `locate` 分别从屏幕到源字形、从原文到可见矩形。双格字形两格指向同一簇。行尾定位偏向最后一个字形。`at` 是期望屏幕行，前文不足时无法填满上方。尾端固定时允许下方留白。淘汰后检查 `was_evicted`，最老行接管定位。`follow()` 回到末尾。
5. `find` 做单源行内的精确字符串搜索，可跨软换行。`max_lines` 限定扫描的源行数。不自动正规化。`edit` 仅替换一个源行内完整簇的区间，不能插入换行，宿主自行限制编辑长度。失败返回 false。
6. 需要绝对滚动条时分批 `measure(budget=2048)`，直到 true。预算单位是源行。`row_number` 可查询已知前缀，`total_rows` 未就绪时为 None，`seek_row` 失败不改变位置。改宽后重新检查。固定源位置本身不依赖全局目录。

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

CLI 和 API 均从 0 编号。工作台的源行与滚动条从 1 编号。CLI 的退出码 0 表示成功，1 表示位置不存在，2 表示输入、参数或 I/O 错误。`--patches` 按输入块输出 NDJSON，分块方式会影响帧数。

## 新增的精确目录接口

`measure(budget~)` 继续按已提交的硬行计费。它返回 true 后，第一次查询总高度仍可能同步排版整个活动行。交互应用可改用 `measure_slice(budget=65536)`。每帧调用一次，返回 false 时先交还控制权，再接着调用。相同参数的 JS 方法叫 `measureSlice`。进度用 `measured_lines()` 或 JS `measuredLines`，不含活动尾行。

- 预算须为正数。每扫描一个 UTF-16 码元计一单位，每个空行、缓存命中或经证明复用的行至少计一单位。单次预算恰好为 1 时允许读完一对代理项，防止无法推进。非正数直接返回 false。
- 分批完成前，`total_rows` 返回 None，`seek_row` 失败，只有已验证前缀能查秩。返回 true 表示此刻连活动尾行都已计算。之后改宽、编辑、缓存冲突或追加可能再次产生工作。改用传统 `measure` 会丢弃未完成的游标并恢复传统语义。
- 此预算约束建表期间的布局扫描量。复制、分配、已就绪后的查找、显式取帧及主线程耗时没有硬上界。对不可信输入仍应限制单行长度。

## 彩色日志

在宿主 `moon.pkg` 导入 `3518936226-afk/moonreflow/ansi`。按 [独立消费者](../examples/consumer/main.mbt) 的方式为每条逻辑输入流保留一个 Parser。原始字节先送给 Decoder.push，逐包把返回的完整 Unicode 字符串传给 Parser.feed。结束时检查 Decoder.finish，继续接收 Parser.finish 返回的残余片段。每片调用 `try_append(f.text, style=f.style.id())` 并检查结果。原子拒收的范围是单片。若需要整批原子性，宿主须预检或暂存。

- 样式为任意 Int32，默认 0。`ansi.style_of` 可还原本调色板的 ID。支持 ESC [ … m 中的复位、1 / 22、30–37、90–97、39 及 38;5;n。空参数按复位处理，索引 0–255，参数区最多 64 码元。未知、超长和截断指令保留在文本中。解析片段不得直接输出到终端。
- 使用 ANSI 子包时，`source` 指剥除受支持指令后的逻辑正文。原始字节及转义串映射由宿主保管。没有使用该包的纯文本视口保留原有输入。
- 用 `styled_rows()` 取帧。Span 的 `start/end` 指向行内原文，`text_start/text_end` 指向这一软行的显示串，`column/columns` 表示屏幕列和格数。跨度都左闭右开。空行没有片段。一个字素簇跨包遇到换色时，采用第一个标量的样式。保护边界的 U+200B 归入后一个片段，`locate` 返回字形本身的显示区间。
- `edit` 用指定样式覆盖实际插入的正文，同文本编辑保持原样。只换色用 `restyle`，须传完整字素区间。`diff_styled` 比较样式、位置和文本，重放规则同普通 diff。更换调色板而 ID 不变时需重新比较实际颜色，参见 [RichRenderer](../integration/openseek/rich.mbt.in)。
