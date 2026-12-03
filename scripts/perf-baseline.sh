#!/bin/sh
# 性能基线：在真机上测 umuo 的四项指标，供跨平台迁移前后对比（docs/CROSS-PLATFORM.md 阶段 -1 / 阶段 0 判据 7）。
# 测法定义见 docs/release/NATIVE-WALKTHROUGH.md「性能测量」；SwiftUI 版与 Rune 原型用同一个脚本、同一个默认键，数字才可比。
#
#   sh scripts/perf-baseline.sh [--hotkey Alt+Cmd+A] <umuo.app> [umuo-vX.Y.Z.dmg]
#
# 输出四项：
#   1. 启动后静置 12 秒的 phys_footprint（footprint -p，与活动监视器一致）
#   2. 静置后空闲 CPU：ps -o %cpu= 每秒采一次、共 5 次的均值与最大值
#   3. .dmg 字节数（没给 .dmg 就标「未提供」）
#   4. 冷启动到撰写窗出现：从 open 起计时，每 100ms 合成一次撰写窗快捷键、每 10ms 查一次窗口，直到出现属于该进程的新窗口；5 次取中位数
#
# 前提：没有任何别的 umuo 实例在跑（有就报错退出，脚本不会替你关）；终端有「辅助功能」授权（合成按键要用）；
# 被测包的撰写窗快捷键已设为 --hotkey 的值（默认空，不注册）；已走完新手引导（启动时弹出的窗口会被当成撰写窗）。
# 脚本只结束自己启动的那个进程。发按键与查窗口用一段内嵌 Swift（swiftc 由 Xcode 命令行工具提供），不加依赖。
set -eu

usage() {
    cat <<'EOF'
用法：sh scripts/perf-baseline.sh [--hotkey 键位] <umuo.app> [umuo.dmg]

  <umuo.app>       要测的 .app（用 release 包，不用 debug 构建或冒烟包）
  [umuo.dmg]       可选：安装包，输出其字节数
  --hotkey 键位    撰写窗快捷键，写法同 settings.json，默认 Alt+Cmd+A（⌥⌘A）。
                   修饰键 Ctrl / Alt / Shift / Cmd，主键限字母或数字；须先在被测包的设置里设成同一个键
  -h, --help       显示本说明

输出：静置 12 秒的 phys_footprint、空闲 CPU 5 次采样的均值与最大值、.dmg 字节数、
冷启动到撰写窗出现的时间（5 次的中位数，附各次原始值）。
前提：没有别的 umuo 实例在跑；终端（或运行脚本的应用）有「辅助功能」授权。任一不满足就报错退出，不输出数据。
EOF
}

die() {
    echo "perf-baseline: $*" >&2
    exit 1
}

hotkey="Alt+Cmd+A"
app=""
dmg=""
while [ $# -gt 0 ]; do
    case "$1" in
        -h | --help) usage; exit 0 ;;
        --hotkey) [ $# -ge 2 ] || die "--hotkey 缺少键位"; hotkey="$2"; shift 2 ;;
        --hotkey=*) hotkey="${1#--hotkey=}"; shift ;;
        -*) die "未知参数 $1（--help 看用法）" ;;
        *)
            if [ -z "$app" ]; then app="$1"
            elif [ -z "$dmg" ]; then dmg="$1"
            else die "多余的参数 $1（--help 看用法）"
            fi
            shift ;;
    esac
done
[ -n "$app" ] || { usage >&2; exit 1; }
app="${app%/}"
[ -d "$app" ] && [ -f "$app/Contents/Info.plist" ] || die "不是 .app 包：$app"
[ -z "$dmg" ] || [ -f "$dmg" ] || die "找不到 .dmg：$dmg"
app=$(cd "$app" && pwd -P)

ROUNDS=5
SETTLE_SECONDS=12
COLD_TIMEOUT_SECONDS=30

# 进程名覆盖现可执行文件 umuo、2026-12-02 前的 umuo-desktop、debug 构建的 Umuo；Rune 原型产物也叫 umuo
running_instances() {
    pgrep -ilx 'umuo|umuo-desktop' || true
}

assert_no_instance() {
    found=$(running_instances)
    if [ -n "$found" ]; then
        echo "perf-baseline: 已有 umuo 实例在跑，先手动退出再测（两份同时在跑时快捷键会注册到另一份）：" >&2
        echo "$found" >&2
        exit 1
    fi
}

assert_no_instance

workdir=$(mktemp -d "${TMPDIR:-/tmp}/umuo-perf.XXXXXX")
launched_pid=""
cleanup() {
    stop_launched
    rm -rf "$workdir"
}
# 只结束本脚本启动的进程（按 pid），绝不按名字 kill
stop_launched() {
    [ -n "$launched_pid" ] || return 0
    if kill -0 "$launched_pid" 2>/dev/null; then
        kill -TERM "$launched_pid" 2>/dev/null || true
        i=0
        while kill -0 "$launched_pid" 2>/dev/null && [ $i -lt 50 ]; do sleep 0.1; i=$((i + 1)); done
        kill -KILL "$launched_pid" 2>/dev/null || true
    fi
    launched_pid=""
}
trap cleanup EXIT
trap 'exit 130' INT TERM

# 内嵌 Swift 辅助程序：ax 查辅助功能授权；pid 找刚启动的进程；cold 做一轮冷启动计时
cat >"$workdir/helper.swift" <<'SWIFT'
import AppKit
import ApplicationServices

func fail(_ message: String, _ code: Int32 = 1) -> Never {
    FileHandle.standardError.write(("perf-baseline: " + message + "\n").data(using: .utf8)!)
    exit(code)
}

/// 找由该 .app 启动的进程（按 bundle 路径比对，不按名字）
func launchedPID(appPath: String) -> pid_t? {
    let target = URL(fileURLWithPath: appPath).resolvingSymlinksInPath().path
    return NSWorkspace.shared.runningApplications.first {
        $0.bundleURL?.resolvingSymlinksInPath().path == target
    }?.processIdentifier
}

func spin(_ seconds: TimeInterval) {
    // 让 NSWorkspace 的运行中应用列表得以刷新
    RunLoop.current.run(until: Date().addingTimeInterval(seconds))
}

/// 键位 → (虚拟键码, 修饰键)。写法同 settings.json：Ctrl+Alt+Shift+Cmd+<键>
// shortcut: 主键只认字母与数字（ANSI 键位），撰写窗默认键够用；要测功能键时再补表
func parseHotkey(_ text: String) -> (CGKeyCode, CGEventFlags)? {
    let letters: [Character: CGKeyCode] = [
        "A": 0, "S": 1, "D": 2, "F": 3, "H": 4, "G": 5, "Z": 6, "X": 7, "C": 8, "V": 9, "B": 11, "Q": 12,
        "W": 13, "E": 14, "R": 15, "Y": 16, "T": 17, "1": 18, "2": 19, "3": 20, "4": 21, "6": 22, "5": 23,
        "9": 25, "7": 26, "8": 28, "0": 29, "O": 31, "U": 32, "I": 34, "P": 35, "L": 37, "J": 38, "K": 40,
        "N": 45, "M": 46,
    ]
    var flags: CGEventFlags = []
    var key: CGKeyCode?
    for part in text.split(separator: "+").map({ $0.trimmingCharacters(in: .whitespaces) }) {
        switch part.lowercased() {
        case "ctrl", "control": flags.insert(.maskControl)
        case "alt", "option", "opt": flags.insert(.maskAlternate)
        case "shift": flags.insert(.maskShift)
        case "cmd", "command": flags.insert(.maskCommand)
        default:
            guard key == nil, part.count == 1, let code = letters[Character(part.uppercased())] else { return nil }
            key = code
        }
    }
    guard let key, !flags.isEmpty else { return nil }
    return (key, flags)
}

func postHotkey(_ key: CGKeyCode, _ flags: CGEventFlags) {
    let source = CGEventSource(stateID: .hidSystemState)
    for down in [true, false] {
        let event = CGEvent(keyboardEventSource: source, virtualKey: key, keyDown: down)
        event?.flags = flags
        event?.post(tap: .cghidEventTap)
    }
}

/// 该进程在屏上的普通窗口：排除菜单栏状态项（状态栏层级及以上）和过小的辅助窗口
func hasWindow(pid: pid_t) -> Bool {
    let statusLevel = Int(CGWindowLevelForKey(.statusWindow))
    let list = CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements], kCGNullWindowID)
        as? [[String: Any]] ?? []
    return list.contains { info in
        guard (info[kCGWindowOwnerPID as String] as? Int).map(pid_t.init) == pid,
              let layer = info[kCGWindowLayer as String] as? Int, layer < statusLevel,
              let bounds = info[kCGWindowBounds as String] as? [String: Double],
              (bounds["Height"] ?? 0) >= 50, (bounds["Width"] ?? 0) >= 50
        else { return false }
        return true
    }
}

let args = CommandLine.arguments
switch args.count > 1 ? args[1] : "" {
case "ax":
    exit(AXIsProcessTrusted() ? 0 : 1)
case "parse":
    exit(parseHotkey(args[2]) == nil ? 1 : 0)
case "pid":
    // pid <app> <timeout 秒>：等进程出现，打印 pid
    let deadline = Date().addingTimeInterval(Double(args[3])!)
    while Date() < deadline {
        if let pid = launchedPID(appPath: args[2]) { print(pid); exit(0) }
        spin(0.1)
    }
    fail("open 之后 \(args[3]) 秒内没找到进程")
case "cold":
    // cold <app> <hotkey> <timeout 秒>：open 起计时，每 10ms 查一次窗口、每 100ms 发一次快捷键，直到该进程出现窗口；打印「毫秒 pid」
    // 撰写键是切换键：窗口一出现就要在下一个按键把它收起前记下，所以查窗口比发键密得多
    guard let (key, flags) = parseHotkey(args[3]) else { fail("无法解析快捷键 \(args[3])") }
    let timeout = Double(args[4])!
    let open = Process()
    open.executableURL = URL(fileURLWithPath: "/usr/bin/open")
    open.arguments = [args[2]]
    let start = DispatchTime.now()
    try! open.run()
    var pid: pid_t?
    var lastPost = -Double.infinity
    while true {
        let elapsed = Double(DispatchTime.now().uptimeNanoseconds - start.uptimeNanoseconds) / 1e9
        if pid == nil { pid = launchedPID(appPath: args[2]) }
        if let pid {
            if hasWindow(pid: pid) {
                print(String(format: "%.0f %d", elapsed * 1000, pid))
                exit(0)
            }
            // 进程出现前不发键：那时按键只会落到前台应用
            if elapsed - lastPost >= 0.1 {
                postHotkey(key, flags)
                lastPost = elapsed
            }
        }
        if elapsed > timeout {
            if let pid { print("0 \(pid)") }
            fail("\(Int(timeout)) 秒内撰写窗没出现：确认被测包的撰写窗快捷键已设为 \(args[3])、已走完新手引导", 2)
        }
        spin(0.01)
    }
default:
    fail("用法：helper ax | parse <键位> | pid <app> <秒> | cold <app> <键位> <秒>")
}
SWIFT

command -v swiftc >/dev/null 2>&1 || die "找不到 swiftc：先装 Xcode 命令行工具（xcode-select --install）"
swiftc -O -o "$workdir/helper" "$workdir/helper.swift" 2>"$workdir/swiftc.log" ||
    { cat "$workdir/swiftc.log" >&2; die "内嵌 Swift 辅助程序编译失败"; }
helper="$workdir/helper"

"$helper" parse "$hotkey" || die "无法解析快捷键 $hotkey（修饰键 Ctrl / Alt / Shift / Cmd，主键限字母或数字）"

# 授权查的是负责进程（运行脚本的终端 / IDE），授权后要重开终端才生效
if ! "$helper" ax; then
    cat >&2 <<'EOF'
perf-baseline: 运行脚本的终端没有「辅助功能」授权，无法合成快捷键，未做任何测量。
  到 系统设置 → 隐私与安全性 → 辅助功能，打开当前终端（Terminal / iTerm / IDE），完全退出终端后重开再跑。
EOF
    exit 1
fi

echo "perf-baseline: 测 $app（快捷键 $hotkey）。测量期间别动键盘鼠标；冷启动时快捷键在 umuo 注册前会发到前台应用，先切到无害的窗口（如访达）。" >&2

# 1、2：单独启动一次，不发任何按键，避免撰写窗影响空闲数据
echo "perf-baseline: 空闲测量：启动后静置 ${SETTLE_SECONDS} 秒…" >&2
open "$app"
launched_pid=$("$helper" pid "$app" "$COLD_TIMEOUT_SECONDS") || die "启动失败"
sleep "$SETTLE_SECONDS"
kill -0 "$launched_pid" 2>/dev/null || die "被测进程在静置期间退出了"
footprint_line=$(footprint -p "$launched_pid" 2>/dev/null | awk '/phys_footprint:/ { print $2, $3; exit }')
[ -n "$footprint_line" ] || die "footprint 没读到 phys_footprint"
cpu_samples=""
i=0
while [ $i -lt $ROUNDS ]; do
    sample=$(ps -o %cpu= -p "$launched_pid" | tr -d ' ')
    [ -n "$sample" ] || die "ps 没读到 CPU（进程退出了？）"
    cpu_samples="$cpu_samples $sample"
    i=$((i + 1))
    if [ $i -lt $ROUNDS ]; then sleep 1; fi
done
stop_launched
cpu_summary=$(echo "$cpu_samples" | tr ' ' '\n' | awk 'NF { s += $1; if (n == 0 || $1 > m) m = $1; n++ } END { printf "均值 %.1f%% / 最大 %.1f%%", s / n, m }')

# 4：冷启动 5 次
cold_samples=""
round=1
while [ $round -le $ROUNDS ]; do
    sleep 2
    assert_no_instance
    echo "perf-baseline: 冷启动第 $round/$ROUNDS 次…" >&2
    set +e
    result=$("$helper" cold "$app" "$hotkey" "$COLD_TIMEOUT_SECONDS")
    status=$?
    set -e
    launched_pid=${result#* }
    [ $status -eq 0 ] || exit 1
    cold_samples="$cold_samples ${result%% *}"
    stop_launched
    round=$((round + 1))
done
cold_median=$(echo "$cold_samples" | tr ' ' '\n' | awk 'NF' | sort -n | awk '{ v[NR] = $1 } END { print v[int((NR + 1) / 2)] }')

if [ -n "$dmg" ]; then
    dmg_line="$(stat -f %z "$dmg") 字节（$dmg）"
else
    dmg_line="未提供"
fi

# 全部测完才输出，中途失败不留半截数据
cat <<EOF
umuo 性能基线
  包：$app
  系统：$(sw_vers -productVersion)（$(sysctl -n machdep.cpu.brand_string)）
  日期：$(date '+%Y-%m-%d %H:%M')
  静置 ${SETTLE_SECONDS} 秒 phys_footprint：$footprint_line
  空闲 CPU（${ROUNDS} 次）：$cpu_summary；原始值$cpu_samples
  .dmg：$dmg_line
  冷启动到撰写窗（$hotkey，${ROUNDS} 次中位数）：${cold_median} ms；原始值$cold_samples
EOF
