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
