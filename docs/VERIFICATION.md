# 复现验收

本地完整运行通过 **40 个阶段**。[原始总报告](../evidence/0.2.0/report.json) 含运行环境、每阶段退出码与耗时、源码摘要、消费者输出、种子及每种操作的分布。最终补齐说明文件后的发行包另做消费者复检，ZIP 摘要以交付目录的 SHA256SUMS 为准。总报告内的本地打包摘要对应该轮运行时的文档快照。

## 最短路径

已装锁定版 MoonBit 时，在源码根目录运行以下命令。快速检查需要 Node 22+、Python 3.12+，不下载依赖。`--sdk` 应指向包含 bin 的 SDK 根目录。使用已配置的 MOON_HOME 时可省略该选项。

```sh
moon test --target wasm-gc --frozen
python -B tools/verify.py
```

生成本机独立的 `work/verify-*/` 目录，包含每阶段日志、实际编译的离线包、测试消费者和报告。指定 `--out work/my-run` 时目录必须尚不存在。若需离线运行，先备好 SDK、编译器和所选附加套件。只要有一个阶段不符合预期，就返回非零状态。

## 源码压缩包的路径

请将源码解压到独立目录。若在其他仓库的被忽略子目录内执行，当前锁定版 `moon package` 可能成功退出却写出空 ZIP。此时 `tools/consumer.py` 会报错。对照检查 `git check-ignore -v README.md`，改在独立目录解压后重试。不要删除外层忽略规则。参见 [打包复验](BUG_JOURNAL.md#packaging)。

## Windows x64 完整复现

使用 PowerShell 7，在新源码目录执行。请先安装 Python 3.14.4、Node 24.20.0（含 npm）和 GCC，原机使用 MinGW GCC 15.2.0。准备步骤会联网下载固定 SDK、core、Oracle 库、Chromium 和 TypeScript，安装范围限于项目 work 目录。请为测试和浏览器缓存预留磁盘空间。

```powershell
./scripts/review.ps1 -Prepare -Full -Viewer -Typecheck -Exact -Bench
```

后续重跑去掉 `-Prepare`。已备好环境时也可使用原始命令，替换 SDK 路径。

```sh
python -B tools/verify.py --sdk work/sdk --full --exact --viewer --typecheck --bench
```

- `--full` 加入原生、OpenSeek、历史失败重放、6 组差分、人工变异和缩小版基准。`--bench` 启用全部大样本。运行时间受硬件和负载影响。
- `--exact` 额外匹配 Node 和 Python 补丁版本。MoonBit 始终按 [锁文件](../toolchain.lock.json) 核对。Windows 使用 [同步 Native 适配](../tools/native_windows.py)，未经修改的 SDK 同步源文件与官方生成的代码连接，未编译需要 MSVC 的事件及线程运行时。`--native skip` 明确放弃此项。
- Linux x64 准备命令和固定 Action 修订见 [工作流](../.github/workflows/verify.yml)。Ubuntu 作业使用 `--native stock`。本机仅检查了工作流结构和归档摘要，尚无 GitHub 执行记录。

## 通过到底代表什么

| 检查 | 本次结果 | 可以排除的问题与边界 |
|---|---|---|
| 格式、公开接口、Unicode 表 | 通过 | 独立目录重新生成接口、官方字形向量，核对 1,114,112 个码点属性 |
| 4 种本地运行路径 | 每种 106 / 106 | 同一套断言在不同后端运行，不能相加成 424 个独立用例 |
| [Unicode 17 边界](https://www.unicode.org/Public/17.0.0/ucd/auxiliary/GraphemeBreakTest.txt) 与 [Emoji](../evidence/0.2.0/emoji.log) | 766 个断点样例，3,944 个完全限定序列 | 断点依据官方向量。两格是产品策略，Unicode 未承诺所有终端一致 |
| [严格 UTF-8](../evidence/0.2.0/utf8.json) | 143,615 次检查 | 与 Node TextDecoder 的 fatal、ignoreBOM 模式对拍，覆盖全部标量值的分批输入、65,536 对字节的两种分片和 12,000 次随机输入 |
| [行高及定位](../evidence/0.2.0/certificates.json) | 17,521 种宽度串，420,504 次秩查询，3,072 次跳转 | 有界穷举，另有数学证明，不能替代真实字形和历史序列测试 |
| 分离消费者 | JS、Wasm-GC、Wasm 输出一致 | 输入拆开中文及 CRLF，固定后追加得到 0 个更新，改宽后仍选中「中-Z」，同时验证 rank=3、total=10 和跨行颜色 |
| [OpenSeek](../integration/openseek/README.md) | 15 / 15，内含 697 组对照 | 仅比较双方约定相同的纯文本与宽度范围 |
| [JS](../evidence/0.2.0/js-api.log) / [CLI](../evidence/0.2.0/cli.log) / TypeScript | 6 + 5 通过，类型检查通过 | 使用打包后的入口，另检查 [低层 ABI](../evidence/0.2.0/foreign.log) |
| [浏览器](../evidence/0.2.0/browser/report.json) | 8 组旅程，6 种视口尺寸，0 个页面错误，0 次外部请求 | 包括导入失败保持旧文档、取消百万行生成、首尾定位，属于离线 Chromium 验证 |

## 新增交互检查

- [paint](../evidence/0.2.0/paint.json) 对 12,000 个含随机标量的输入做显示宽度、分段边界、反查和命中往返。种子 731209。这是变形测试，与外部分词器验证分开。
- [slices](../evidence/0.2.0/slices.json) 使用种子 61219，比较分片与按行目录。24,534 次调用、4,765 次就绪后跳转。两条路径共享基础排版器。
- [样式对照](../style_oracle_test.mbt) 用逐字符稠密模型执行 240 次确定性单行 ASCII 随机操作，重放补丁并检查旧帧不变。多行和复杂字素另有固定用例。
- [彩色示例](../evidence/0.2.0/palette/report.json) 在两个视口核对跨行颜色、逐标量与整段等价、点击坐标及不识别指令的处理。可单独运行 `python -B tools/colors.py out/local/ColorLogs.html --check work/palette/report.json`。

## 找反例的方式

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

[变异初次结果](../evidence/mutation-initial.json) 有 1 个存活。补充锚点高度收缩测试后，[本版 27 个变异](../evidence/0.2.0/mutation.json) 全被检出，恢复后的控制组通过。变异是人工设定，实际开发缺陷另见 [BUG_JOURNAL](BUG_JOURNAL.md)。
