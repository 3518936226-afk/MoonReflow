# 赛事核查和证据索引

> 历史记录。下文保留 2026-12-20 的本地候选版状态。公开版与后续增量见[变更记录](../CHANGELOG.md)和[在线测试](https://github.com/3518936226-afk/MoonReflow/actions)。

北京时间 2026-12-20 复查官网，飞书章程本轮未能直接读取。本页供技术复核和准备答辩，不能直接代替参赛者本人撰写的申报书。

## 资格与当前状态

[十二月官网](https://moonbitlang.github.io/Hackathon2026/) 和 [当时官网源文件](https://github.com/moonbitlang/Hackathon2026/blob/7d21879969c2b321d3f5deb37d631028272ef935/src/App.tsx#L103-L137) 将 11 月至次年 1 月归入第二赛季度。新项目应完成月度验收，维护项目另有渠道。季度、半年度、年度分别评定，当前没有任何已报名、已入围或已获奖的结论。

- [官方验收条款](https://github.com/moonbitlang/Hackathon2026/blob/7d21879969c2b321d3f5deb37d631028272ef935/src/App.tsx#L212-L234) 要求 MoonBit 主实现、公开可追溯的持续提交、可运行说明与测试、开源合规以及对 AI 工作的掌握。**当前仓库只在本地。公开开发与报名仍未完成。** 本地时间线不能单独证明公开持续开发。
- 正式提交前重查 [正式章程](https://bxup9uklfcb.feishu.cn/wiki/Dx4Bwd6D1i3GfHkajQCcF7SznEd) 和 [十二月表单](https://bxup9uklfcb.feishu.cn/share/base/form/shrcnWUMlgpbwHaXgzV7HmNhNhg)，核实新项目通道。按目前取得的社区说明准备，由选手本人独立撰写一页 Markdown，说明通用性和核心功能，至少给出三个完整预期场景。报名时核对参与季度评选的选项。只提交本项目真实完成的工作。
- 信息有版本差异。官网页面列出最多三人、截止时间以通知为准。[十二月社区核查](https://github.com/Milky2018/osc2026-guide/blob/a8ce738b2832647ba5c34dbf9cda078d4d9ffab3/references/2026-09-12-hackathon-research.md) 记载个人参赛、12 月 31 日 23:59 截止，并提示部分表单仍有旧提交数量文字。暂按个人参赛和上述日期前完成来准备，实际以主办方最新章程、通知与表单为准。不要为凑数量拆提交或倒填历史。官网还要求选手加入赛事交流群，群昵称改为 GitHub ID。

## 证据评审

[往期四项各 25 分的公开页面](https://github.com/moonbitlang/Hackathon2026/blob/8b41a668576c9a32ba92ffba7d9f575285883e34/src/App.tsx#L774-L782) 对应首季。本期最终权重未获得同等明确的确认。下面沿用旧尺度做严格的内部模拟，评分不代表官方判断或获奖概率。公开资格单独审查。

| 维度 | Codex 0.3.2 | 可现场核对 | 主要扣分理由 |
|---|---:|---|---|
| 工程深度与实现强度 | 22 / 25 | [两个真实宿主](ECOSYSTEM.md)、[独立消费者](../examples/consumer/main.mbt)、[可交互日志示例](../examples/moonetui/README.md) | 完整 Windows Native、终端与移动真机覆盖有限 |
| 技术贡献与攻关 | 22 / 25 | [行高充分条件](ARCHITECTURE.md)、[三版改宽及真实组件计时](BENCHMARK.md)、[去除整行传递后的编辑](../evidence/0.3.2/edit.json) | 制表符仍会全扫，长段宽度冲突可能掩盖编号，极长行仍可能阻塞 |
| 生态增量 | 15 / 25 | [实际终端操作](../evidence/0.3.2/moonetui/conpty.json)、[OpenSeek](../integration/openseek/README.md)、[新手试用](../evidence/0.3.2/consumer/pilot.json) | 仅在本地接入，缺少独立安装、真实用户及上游维护 |
| 开发与验证能力 | 23 / 25 | [真实错误](BUG_JOURNAL.md)、[参考模型和变异](VERIFICATION.md)、[原版 Linux](../evidence/0.3.2/linux-native.txt) | 线上 CI、独立机器和实体终端矩阵尚缺 |

合计 **82 / 100**。Codex 对 0.2.0、0.3.0 和 0.3.1 的同口径估分分别为 71、78 和 78。本次增加的 4 分来自可直接操作的上游日志接入、编辑正确性与跨语言成本改进、可解压试用的下游材料。生态项仍扣掉 10 分。AI 试用没有计入外部用户。若资格不满足，技术分无法补救。

[反重力独立复评](AI_WORKFLOW.md) 工程 22、技术 21、生态 15、验证 22，合计 **80 / 100**。分差在于对超宽段退化、同机试验与跨环境缺口的扣分。两方均认为当前能交付本地试用，尚无证据将外部采用列为成果。

## 公开前需要的决定

1. 由参赛者确认身份、组别、当期截止日期、群要求以及是否同意公开完整开发历史。公开之前复核授权与许可、压缩文件内容及公开仓库地址。已有的本地历史不等同于持续公开记录。
2. 获授权后在公开仓库继续真实开发，运行远程 CI。保留失败与修复。只有实际执行成功才能列出运行链接。Mooncakes 发布和向其他仓库提 PR 均需要单独确认，未将包发布视作已核实的硬性参赛条件。
3. 让有实际日志阅读需求的外部开发者从 [最小工作区](../examples/consumer/START_HERE.md) 开始，报告环境、首屏耗时、接入改动、能否回退和保留或放弃原因。准备 [现场演示](DEMO.md)，由参赛者本人解释关键代码。

以上动作尚未在外部执行。本页是事实索引和核对清单，个人申请由参赛者撰写。
