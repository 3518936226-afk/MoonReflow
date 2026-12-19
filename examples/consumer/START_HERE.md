# 用自己的程序试用 MoonReflow

本地示例需要 MoonBit 1.0.0-rc2+ca74ebe6d 和它配套的 core（moon 0.1.20261207）。请先解压整个目录，在本文件所在目录打开终端。用 `moon version --all` 检查版本。运行以下命令不需要注册账号或发布依赖。

```sh
cd reader
moon run . --target wasm-gc --release --frozen -d
moon test checks --target wasm-gc --frozen -d
```

第一条 MoonBit 命令应输出以下六行，第二条应通过一项测试。

```text
ABC中-Z
held updates=0
中-Z
rank=3, total=10
CI 错# / 4:ok
row0 cols=6, units=5
```

打开 `reader/main.mbt`。第一部分将输入拆成真实字节包，找到并固定“中”，接收更多文字后把窗口缩窄。末尾部分接收两次被截开的彩色日志，先限制行长并验证失败没有改变旧状态，再原包重试。单独的 `reader/checks/` 检查没有正文的换色包也必须遵守新的行长上限。

## 试自己的文本

在 `reader` 子目录先运行 `moon run quick --target wasm-gc --frozen -d`。这个最小程序把“检查”固定在第二个可见行。然后打开 `reader/quick/main.mbt`，把模拟日志、搜索词和宽度改成自己的例子，重复运行。原来的主程序和测试可随时用于对照。

## 带入现有项目

工作区根目录的 `moon.work` 只列出 `lib` 和 `reader`。库代码来自独立的 MoonBit 包，阅读器使用公开 API。接入现有应用时，保留自己的模块名，参考 `reader/moon.mod` 和 `reader/moon.pkg` 声明依赖和包导入，将 `lib` 加到自己的本地工作区。阅读 `lib/docs/API.md`、`lib/docs/LIMITATIONS.md` 和许可文件了解契约与边界。

这个包只包含库和下游样例。完整的差分验证、基准、宿主对照和命令行工具在同版本的完整源码包中。
