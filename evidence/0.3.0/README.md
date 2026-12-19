# 本地运行记录

用 `python -B tools/audit.py` 从源码根目录读取这些记录，检查源码摘要、计时分位数、帧长度和执行结果之间的一致性。用 [复现命令](../../docs/VERIFICATION.md) 重新运行完整套件。二者解决不同的问题。

| 文件 | 来自哪里 |
|---|---|
| [report.json](report.json) | 49 步 Windows x64 正式运行。沙箱内 Python 平台查询的 arch 字段为空，保留原值。编译器和运行时版本见 report 与 toolchain.lock |
| [first](first/report.json) | 增加下游降限测试、格式化消费示例和加入 ring 阶段之前的 48 步运行。核心库及六个打包产物摘要与正式运行相同。这里只另保留其改宽原始记录 |
| [linux-native.txt](linux-native.txt)、[环境](linux-native.json)、[输入清单](linux-inputs.json) | x86_64 客户机原版 Native 输出。日志移除串口 CR 和行末空白。宿主工作区来自第一轮 Windows 准备的源码与已校验依赖，消费者使用最终样例。主报告中三个后端的终端记录与 Native 逐字节相同 |
| [moonetui](moonetui/result.json) | 三后端摘要、JS 原始字节流和 xterm.js 观测值。实际输出见 [js.ndjson](moonetui/js.ndjson) 的 stream 属性 |
| [styled.json](styled.json)、oracle 系列、[ring.json](ring.json) | 外部样式模型、外部普通模型、共享基础排版器的目录压力验证。各自记录种子或轮次及观测数量 |
| [bench-fit](bench-fit/summary.json)、[bench-interactive](bench-interactive/summary.json)、[bench-run](bench-run/summary.json)、[host.json](host.json) | 逐进程和汇总计时。单位及采样方法见 [基准](../../docs/BENCHMARK.md)。用户界面测时包含主动让出事件循环的开销，不与 Node 计时混用 |
| [walkthrough.json](walkthrough.json) | 视频的画面说明、时长、编码和摘要。实际视频放在独立的离线包 |
| [早期错误与复核](../../docs/BUG_JOURNAL.md) | failures 下保存 OpenSeek 格宽探针、旧帧所有权断言摘录、首轮变异以及首次 Linux 依赖警告。文本仅去除回车、行尾空白或标明摘录，不包含本机工作路径。首轮 Linux 计数包含消费端测试，最终拆分计数 |

核对程序的反向检查在临时副本完成。分别改动一份改宽汇总、一次交互输入的文件摘要、首个终端帧中的字母、变异状态、Native 退出标志和浏览器的坏输入拒绝标志。六项都被拒绝，恢复原记录后重新通过。见 [检测位置](failures/record-checks.json)。此方法发现不一致，不能证明文件来源。
