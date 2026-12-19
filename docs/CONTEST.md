# 赛事核查和证据索引

北京时间 2026-12-19 复查官网，飞书章程本轮未能直接读取。本页供技术复核和准备答辩，不能直接代替参赛者本人撰写的申报书。

## 资格与当前状态

[十二月官网](https://moonbitlang.github.io/Hackathon2026/) 和 [当时官网源文件](https://github.com/moonbitlang/Hackathon2026/blob/7d21879969c2b321d3f5deb37d631028272ef935/src/App.tsx#L103-L137) 将 11 月至次年 1 月归入第二赛季度。新项目应完成月度验收，维护项目另有渠道。季度、半年度、年度分别评定，当前没有任何已报名、已入围或已获奖的结论。

- [官方验收条款](https://github.com/moonbitlang/Hackathon2026/blob/7d21879969c2b321d3f5deb37d631028272ef935/src/App.tsx#L212-L234) 要求 MoonBit 主实现、公开可追溯的持续提交、可运行说明与测试、开源合规以及对 AI 工作的掌握。**当前仓库只在本地。公开开发与报名仍未完成。** 本地时间线不能单独证明公开持续开发。
- 按 [正式章程](https://bxup9uklfcb.feishu.cn/wiki/Dx4Bwd6D1i3GfHkajQCcF7SznEd) 和 [十二月表单](https://bxup9uklfcb.feishu.cn/share/base/form/shrcnWUMlgpbwHaXgzV7HmNhNhg) 准备新项目通道。由选手本人独立撰写一页 Markdown，说明通用性和核心功能，至少给出三个完整预期场景。报名时核对参与季度评选的选项。只提交本项目真实完成的工作。
- 信息有版本差异。官网页面列出最多三人、截止时间以通知为准。[十二月社区核查](https://github.com/Milky2018/osc2026-guide/blob/a8ce738b2832647ba5c34dbf9cda078d4d9ffab3/references/2026-09-12-hackathon-research.md) 记载个人参赛、12 月 31 日 23:59 截止，并提示部分表单仍有旧提交数量文字。暂按个人参赛和上述日期前完成来准备，实际以主办方最新章程、通知与表单为准。不要为凑数量拆提交或倒填历史。

## 证据评审

[往期四项各 25 分的公开页面](https://github.com/moonbitlang/Hackathon2026/blob/8b41a668576c9a32ba92ffba7d9f575285883e34/src/App.tsx#L774-L782) 对应首季。本期最终权重未获得同等明确的确认。下面沿用旧尺度做严格的内部模拟，评分不代表官方判断或获奖概率。公开资格单独审查。

| 维度 | 暂评 | 可现场核对 | 扣分理由 |
|---|---:|---|---|
| 工程深度与实现强度 | 19 / 25 | [局部真实宿主](../integration/openseek/README.md)、[独立包消费者](../examples/consumer/main.mbt)、离线工作台 | 完整宿主和标准跨平台 Native 仍缺 |
| 技术贡献与攻关 | 19 / 25 | [坐标、冷热路径、行高充分条件](ARCHITECTURE.md)、[边界穷举](../evidence/0.2.0/certificates.json) | 建表可暂停，极长行取帧和频繁改高仍有退化 |
| 生态增量 | 12 / 25 | [注册表与同类比较](ECOSYSTEM.md)、[宿主数据](../evidence/0.2.0/host.json) | 本地适配尚未转化为外部安装、贡献和持续使用 |
| 开发与验证 | 21 / 25 | [真实失败](BUG_JOURNAL.md)、[独立模型和变异](VERIFICATION.md)、[CI](../.github/workflows/verify.yml) | 线上 CI、跨机复核和真实终端矩阵尚缺 |

合计 **71 / 100**。以旧版独立复核的 65.5 为校准参考。新增多样式接入、建表分片和复现证据改善了技术判断。原作者上轮自评 74 采用更宽松的证据标准，两次自评不作版本增幅比较。优先拿到另一名开发者对真实接入的复现。新增更多内置样例无法替代这项证据。产品侧另见 [FINAL_REVIEW](../FINAL_REVIEW.md)。

## 参赛者需要亲自完成

理解并能现场解释一次原文定位、一次失败复现以及一个优化代价。待授权后公开原始历史，确认远程构建，从干净源码复现，核对许可证与本人贡献说明。本人撰写并提交申报材料，保留主办方的资格与验收回执。没有替用户联系外部人员、创建仓库、推送、发布包或提交表单。
