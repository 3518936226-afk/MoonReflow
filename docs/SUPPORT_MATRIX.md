# 支持矩阵 · 0.2.0

| 层 | 已有本地证据 | 未覆盖 |
|---|---|---|
| MoonBit JS、Wasm-GC、Wasm | Windows x64 各 106 项，独立打包消费者各运行一次 | 其他操作系统、移动真机 |
| Windows Native | GCC 15.2，按官方生成计划运行同步子集 106 项 | 原版 Windows 运行时要求 MSVC，未跑通完整 stock Native |
| Linux Native | 已准备 CI 作业 | 未取得线上运行结果 |
| 字形 | Unicode 17 官方断点样例 766 条，完全限定 Emoji 3944 条按本库宽度策略检查 | 字体像素、语言断词、双向重排 |
| OpenSeek | 固定源码局部接入，Wasm 15 项，含 697 组相交排版语义 | 完整应用及上游采用 |
| 行内颜色 | MoonBit 样式区间、SGR 子包、OpenSeek 多片段、独立彩色示例 | 标准 JS 和 CLI 仍为纯文本接口 |
| 浏览器 | 离线 Chromium，桌面和触摸视口 | Safari、Firefox、真实移动浏览器 |
| JS / Node | 本地打包库、CLI、TypeScript 严格检查 | npm 分发和跨进程传输稳定协议 |

[验证方法](VERIFICATION.md) · [范围约束](LIMITATIONS.md)
