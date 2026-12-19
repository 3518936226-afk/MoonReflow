# 赛事核查和证据索引

北京时间 2026-12-19 复查官网，飞书章程本轮未能直接读取。本页供技术复核和准备答辩，不能直接代替参赛者本人撰写的申报书。

## 资格与当前状态

[十二月官网](https://moonbitlang.github.io/Hackathon2026/) 和 [当时官网源文件](https://github.com/moonbitlang/Hackathon2026/blob/7d21879969c2b321d3f5deb37d631028272ef935/src/App.tsx#L103-L137) 将 11 月至次年 1 月归入第二赛季度。新项目应完成月度验收，维护项目另有渠道。季度、半年度、年度分别评定，当前没有任何已报名、已入围或已获奖的结论。

- [官方验收条款](https://github.com/moonbitlang/Hackathon2026/blob/7d21879969c2b321d3f5deb37d631028272ef935/src/App.tsx#L212-L234) 要求 MoonBit 主实现、公开可追溯的持续提交、可运行说明与测试、开源合规以及对 AI 工作的掌握。**当前仓库只在本地。公开开发与报名仍未完成。** 本地时间线不能单独证明公开持续开发。
- 正式提交前重查 [正式章程](https://bxup9uklfcb.feishu.cn/wiki/Dx4Bwd6D1i3GfHkajQCcF7SznEd) 和 [十二月表单](https://bxup9uklfcb.feishu.cn/share/base/form/shrcnWUMlgpbwHaXgzV7HmNhNhg)，核实新项目通道。按目前取得的社区说明准备，由选手本人独立撰写一页 Markdown，说明通用性和核心功能，至少给出三个完整预期场景。报名时核对参与季度评选的选项。只提交本项目真实完成的工作。
- 信息有版本差异。官网页面列出最多三人、截止时间以通知为准。[十二月社区核查](https://github.com/Milky2018/osc2026-guide/blob/a8ce738b2832647ba5c34dbf9cda078d4d9ffab3/references/2026-09-12-hackathon-research.md) 记载个人参赛、12 月 31 日 23:59 截止，并提示部分表单仍有旧提交数量文字。暂按个人参赛和上述日期前完成来准备，实际以主办方最新章程、通知与表单为准。不要为凑数量拆提交或倒填历史。官网还要求选手加入赛事交流群，群昵称改为 GitHub ID。

## 证据评审

[往期四项各 25 分的公开页面](https://github.com/moonbitlang/Hackathon2026/blob/8b41a668576c9a32ba92ffba7d9f575285883e34/src/App.tsx#L774-L782) 对应首季。本期最终权重未获得同等明确的确认。下面沿用旧尺度做严格的内部模拟，评分不代表官方判断或获奖概率。公开资格单独审查。

| 维度 | 0.3.0 暂评 | 可现场核对 | 主要扣分理由 |
|---|---:|---|---|
| 工程深度与实现强度 | 21 / 25 | [两个真实宿主](ECOSYSTEM.md)、[独立消费者](../examples/consumer/main.mbt)、彩色读取器与回放 | Windows 官方完整 Native 未通过验证。宿主和移动设备覆盖有限 |
| 技术贡献与攻关 | 21 / 25 | [行高充分条件](ARCHITECTURE.md)、[同输入三版实验](BENCHMARK.md)、[跨页和热行](../evidence/0.3.0/ring.json) | 含制表符的记录仍会全扫，极长行取帧和高频更正会阻塞 |
| 生态增量 | 13 / 25 | [真实组件缩窄](../evidence/0.3.0/moonetui/xterm.json)、[OpenSeek](../integration/openseek/README.md) 和 [注册表索引](../evidence/ecosystem/registry-03.json) | 两套本地接入可以复查。缺少独立安装、实际用户和上游长期维护 |
| 开发与验证能力 | 23 / 25 | [真实失败](BUG_JOURNAL.md)、[独立模型和变异](VERIFICATION.md)、[原版 Linux 运行](../evidence/0.3.0/linux-native.txt) | 线上 CI、独立机器和真实终端矩阵尚缺 |

合计 **78 / 100**。这是开发方按可见技术成果作的内部估计。0.2.0 同口径为 71。增加的分数来自可实测的改宽收益、跨宿主色彩与位置、外部样式模型及原版 Native 反馈。没有增加外部使用人数。若资格不满足，技术分无法补救。

## 公开前需要的决定

1. 由参赛者确认身份、组别、当期截止日期、群要求以及是否同意公开完整开发历史。公开之前复核授权与许可、压缩文件内容及公开仓库地址。已有的本地历史不等同于持续公开记录。
2. 获授权后在公开仓库继续真实开发，运行远程 CI。保留失败与修复。只有实际执行成功才能列出运行链接。Mooncakes 发布和向其他仓库提 PR 均需要单独确认，未将包发布视作已核实的硬性参赛条件。
3. 让有实际日志阅读需求的外部开发者从 [最小工作区](../examples/consumer/START_HERE.md) 开始，报告环境、首屏耗时、接入改动、能否回退和保留或放弃原因。准备 [现场演示](DEMO.md)，由参赛者本人解释关键代码。

以上动作尚未在外部执行。本页是事实索引和核对清单，个人申请由参赛者撰写。
