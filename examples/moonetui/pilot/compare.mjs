import { openSync, fstatSync, readSync, closeSync } from "node:fs";
import { run_pilot } from "./pilot.mjs";

const MAX_BYTES = 128 * 1024;
const MAX_LINE_ARG = 2147483647;

const NOTE_ZH = {
  ok: "画面通过",
  rendered_strip_blank: "渲染结果为空白条带",
  render_fallback_blank: "回退导致渲染为空白条带",
  render_fallback_substituted: "渲染回退替换了显示字符",
  render_fallback: "视口内存在渲染宽度回退",
  rendered_strip_mismatch: "渲染条带与视图行文本不一致",
  viewport_row_mismatch: "视口其他可见行与渲染条带不一致",
  row_display_substituted: "视图行发生显示替换",
  source_text_mismatch: "视图行文本与原文切片不一致",
  target_row_blank_unverifiable: "目标行首段全空白，无法可靠证明渲染内容",
  row_identity_mismatch: "视图行号或原文偏移错位",
  row_range_invalid: "视图行原文切片范围异常",
  target_off_screen: "目标行不在可见视口内",
  missing_viewport_row: "视图行数据缺失",
  hit_position_mismatch:
    "画面已核对，但目标行起点位置无法反查回偏移 0（常见于行首零宽字符）",
  start_column_mismatch: "画面已核对，但目标行起点不在第 0 列",
};

function translateError(msg) {
  if (msg.startsWith("insufficient trailing context")) {
    return "目标行后方上下文不足：80 列下从目标行到末尾需至少 5 个可见渲染行（通常目标行后至少需 4 行）";
  }
  const map = {
    "usage: node compare.mjs [--json] <utf8-log-file> <1-based-line-number>":
      "用法：node compare.mjs [--json] <本地UTF8纯文本文件> <1起算行号>",
    "invalid arguments: expect regular file path and positive 1-based line number":
      "参数无效：请提供本地普通文件路径和正整数 1 起算行号",
    "line number out of supported range": "行号超出支持的整数范围",
    "input must be a regular file": "输入必须是本地普通文件",
    "input file is empty": "输入文件为空",
    "input is empty": "输入为空",
    "input contains only whitespace": "输入仅包含空白字符，无法进行定位对照",
    "input exceeds 128 KiB limit": "输入超出 128 KiB 上限",
    "input exceeds 2000 line limit": "输入超出 2000 行上限",
    "failed to read local regular file": "无法读取本地普通文件",
    "input must be valid UTF-8": "输入必须是合法 UTF-8 文本",
    "control character in input": "输入包含不支持的控制字符（仅允许纯文本及 LF/CRLF/TAB）",
    "line number out of range": "行号超出文件总行数范围",
    "selected line must be non-empty": "目标行为空行或仅含空白，请选择非空记录行",
    "failed to pin selected line": "未能锚定目标行",
    "invalid output from pilot module": "试点模块返回了无效结果",
    "pilot check rejected input": "输入未通过试点校验",
  };
  return map[msg] ?? msg;
}

function noteText(note) {
  return NOTE_ZH[note] ?? String(note || "未知异常");
}

function formatReport(report) {
  const {summary: s, phases} = report;
  const rich = phases.filter(p => p.rich_log.aligned).length;
  const flow = phases.filter(p => p.reflow_log.aligned).length;
  const shifts = phases.filter(p => p.rich_log.fixed_scroll_drift !== 0)
    .map(p => p.width + " 列偏移 " + p.rich_log.fixed_scroll_drift + " 行");
  const failed =
    phases.find(p => !p.reflow_log.screen_verified) ??
    phases.find(
      p =>
        !p.reflow_log.aligned &&
        p.reflow_log.verify_note &&
        p.reflow_log.verify_note !== "ok",
    );
  const lines = [
    "共 " + report.initial_records + " 条记录，选中第 " + report.target_line + " 条开头，模拟追加 2 条。",
    "宽度 80 → 36 → 20 → 80。定位和画面核对共 " + phases.length + " 次。",
    "RichLog 通过 " + rich + " 次，ReflowLog 通过 " + flow + " 次。"
  ];
  if (!s.all_fair) lines.push("视口边界限制了定位，本次无法公平比较。");
  else if (!s.rich_log_all_aligned || !s.reflow_log_all_aligned) {
    const reason = failed
      ? noteText(failed.reflow_log.verify_note) + "。"
      : !s.rich_log_all_aligned
        ? "RichLog 目标行位置或源文画面核对未通过。"
        : "";
    lines.push("部分位置或画面未通过核对。" + reason + "请用 --json 查看详情。");
  } else {
    lines.push(shifts.length ? "如果固定旧滚动位置，" + shifts.join("，") + "。" : "旧滚动位置没有偏移，这份样本无需额外定位。");
    if (s.append_only_tie) lines.push("只追加时，两种方案都无需重新提交旧记录。");
  }
  lines.push("三次改宽合计，完整重写的 RichLog 方案重新提交 " + s.rich_log_resubmitted_records +
    " 条记录，ReflowLog 重新提交 " + s.reflow_log_resubmitted_records + " 条。");
  lines.push("这里统计宿主调用量，未测运行速度。");
  return lines.join("\n") + "\n";
}

const args = process.argv.slice(2);
const jsonMode = args[0] === "--json";
const rest = jsonMode ? args.slice(1) : args;

function fail(message) {
  if (jsonMode) {
    process.stderr.write(JSON.stringify({ ok: false, error: message }) + "\n");
  } else {
    process.stderr.write(`${translateError(message)}\n`);
  }
  process.exit(1);
}

if (rest.length !== 2) {
  fail("usage: node compare.mjs [--json] <utf8-log-file> <1-based-line-number>");
}

const [filePath, lineArg] = rest;
if (!filePath || filePath.startsWith("-") || !/^[1-9][0-9]*$/.test(lineArg)) {
  fail("invalid arguments: expect regular file path and positive 1-based line number");
}
const lineNo = Number(lineArg);
if (!Number.isSafeInteger(lineNo) || lineNo > MAX_LINE_ARG) {
  fail("line number out of supported range");
}

let fd = -1;
let rawBytes = null;
let readErr = null;
try {
  fd = openSync(filePath, "r");
  const st = fstatSync(fd);
  if (!st.isFile()) {
    readErr = "input must be a regular file";
  } else if (st.size === 0) {
    readErr = "input file is empty";
  } else if (st.size > MAX_BYTES) {
    readErr = "input exceeds 128 KiB limit";
  } else {
    const buf = Buffer.allocUnsafe(MAX_BYTES + 1);
    let total = 0;
    while (total <= MAX_BYTES) {
      const n = readSync(fd, buf, total, buf.length - total, null);
      if (n === 0) break;
      total += n;
    }
    if (total === 0) {
      readErr = "input file is empty";
    } else if (total > MAX_BYTES) {
      readErr = "input exceeds 128 KiB limit";
    } else {
      rawBytes = buf.subarray(0, total);
    }
  }
} catch {
  readErr = "failed to read local regular file";
} finally {
  if (fd >= 0) {
    try {
      closeSync(fd);
    } catch {}
  }
}
if (readErr) {
  fail(readErr);
}

let text;
try {
  text = new TextDecoder("utf-8", { fatal: true }).decode(rawBytes);
} catch {
  fail("input must be valid UTF-8");
}

const output = run_pilot(text, lineNo);
let parsed;
try {
  parsed = JSON.parse(output);
} catch {
  fail("invalid output from pilot module");
}

if (!parsed || !parsed.summary || !Array.isArray(parsed.phases)) {
  fail(
    parsed && typeof parsed.error === "string"
      ? parsed.error
      : "pilot check rejected input",
  );
}

if (!parsed.ok) process.exitCode = 2;
if (jsonMode) {
  process.stdout.write(output + "\n");
} else {
  process.stdout.write(formatReport(parsed));
}
