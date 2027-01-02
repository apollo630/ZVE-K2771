#!/usr/bin/env python3
"""All measurements of task B2 on a Raspberry Pi 4B. usage: sudo python3 bench/measure.py [--minutes 30] [--quick] [--dummy] [--out FILE]

Nothing may be connected to the GPIO pins yet; they are only read. The settings of Linux that are changed here are restored at the end.
The result is one text file without names, addresses or serial numbers."""
import argparse
import glob
import os
import platform
import re
import signal
import subprocess
import sys
import time

HERE = os.path.dirname(os.path.abspath(__file__))
BUILD = os.path.join(HERE, "..", "build")
BENCH = os.path.join(BUILD, "bench")
ROM = os.path.join(BUILD, "speed.rom")
CPU, LINK, OTHERS = 3, 2, (0, 1)        # cores: emulated CPU, link to the FPGA, everything else
GOVERNORS = "/sys/devices/system/cpu/cpu*/cpufreq/scaling_governor"
LIMITS = ["/proc/sys/kernel/sched_rt_runtime_us"]
FAIR = "/sys/kernel/debug/sched/fair_server/cpu%d/runtime"

p = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
p.add_argument("--minutes", type=float, default=30, help="length of the last part with full load")
p.add_argument("--quick", action="store_true", help="everything short, only to see that it works")
p.add_argument("--dummy", action="store_true", help="on another computer: no GPIO registers")
p.add_argument("--out")
args = p.parse_args()
T = 1 if args.quick else 20
MINUTES = 0.1 if args.quick else args.minutes
out = None
running = []
saved = {}


def say(text=""):
    print(text, flush=True)
    out.write(text + "\n")
    out.flush()


def read(path, default=""):
    try:
        with open(path) as f:
            return f.read().replace("\0", "").strip()
    except OSError:
        return default


def change(path, value):
    """Write a setting and remember the old value"""
    old = read(path, None)
    if old is None or old == value:
        return
    try:
        with open(path, "w") as f:
            f.write(value)
        saved.setdefault(path, old)
    except OSError as e:
        say("  (%s not changed: %s)" % (path, e.strerror))


def restore(paths=None):
    for path in list(saved) if paths is None else paths:
        if path in saved:
            try:
                with open(path, "w") as f:
                    f.write(saved.pop(path))
            except OSError as e:
                print("not restored: %s: %s" % (path, e), file=sys.stderr)


def vc(what):
    try:
        r = subprocess.run(["vcgencmd"] + what.split(), capture_output=True, text=True, timeout=10)
        return r.stdout.strip() if r.returncode == 0 else ""
    except (OSError, subprocess.TimeoutExpired):
        return ""


def temperature():
    t = read("/sys/class/thermal/thermal_zone0/temp")
    return int(t) / 1000 if t else 0.0


def clock():
    f = vc("measure_clock arm").partition("=")[2]
    return int(f) / 1e6 if f else int(read("/sys/devices/system/cpu/cpu%d/cpufreq/scaling_cur_freq" % CPU, "0")) / 1e3


def start(words, **more):
    q = subprocess.Popen([BENCH] + [str(w) for w in words], stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True, **more)
    running.append(q)
    return q


def end(q):
    text = q.communicate()[0].rstrip()
    running.remove(q)
    return text + ("" if q.returncode == 0 else "\n  FAILED, code %s" % q.returncode)


def load_on(seconds):
    return [start(["--core", OTHERS[0], "load", seconds, os.path.join(BUILD, "load.tmp")]), start(["--core", OTHERS[1], "load", seconds])]


def one(title, words, load=False):
    others = []
    if load:
        others = load_on(3600)
        time.sleep(1)
    text = end(start(words))
    for q in others:
        if q.poll() is not None:        # must still have been working
            text += "\n  FAILED: load ended: " + q.stdout.read()
        q.terminate()
        q.communicate()
        running.remove(q)
    say("%s%s [%.0f °C, %.0f MHz]" % (title, ", others under load" if load else "", temperature(), clock()))
    for line in text.splitlines():
        say("  " + line)


def no_limits():
    """Linux takes 5 % of the time away from real-time programs. Not wanted on the two cores of the emulator"""
    change(LIMITS[0], "-1")
    for core in (CPU, LINK):
        change(FAIR % core, "0")


def dummy(words):
    return ["--dummy"] + words if args.dummy else words


def system():
    say("measure.py of %s%s" % (time.strftime("%Y-%m-%d %H:%M"), ", quick" if args.quick else ""))
    say("computer: " + read("/proc/device-tree/model", platform.machine()))
    for name in ("Revision",):
        m = re.search(r"^%s\s*: (\S+)" % name, read("/proc/cpuinfo"), re.M)
        say("board revision: " + (m.group(1) if m else "?"))
    say("memory: %d MByte" % (int(re.search(r"MemTotal:\s+(\d+)", read("/proc/meminfo")).group(1)) // 1024))
    say("system: %s, Linux %s %s" % (re.search(r'PRETTY_NAME="(.*)"', read("/etc/os-release")).group(1), platform.release(), platform.version().split(" (")[0]))
    say("boot loader: " + (re.sub(r"\s*\n\s*", ", ", vc("bootloader_version")) or "?"))
    say("isolated cores: " + (read("/sys/devices/system/cpu/isolated") or "none"))
    say("compiler: " + subprocess.run(["gcc", "--version"], capture_output=True, text=True).stdout.splitlines()[0])
    say("supply and temperature: " + (vc("get_throttled") or "?") + "  (throttled=0x0 is good)")
    say()


def soak(isolated):
    """Emulator, GPIO and load at the same time for a long time"""
    seconds = MINUTES * 60
    rt = ["--fifo"] if isolated else []
    say("--- %g minutes: emulated CPU on core %d, GPIO on core %d, load on cores 0 and 1, %s" % (MINUTES, CPU, LINK, "real-time priority without limits" if rt else "normal priority"))
    others = load_on(seconds + 60)
    emu = start(rt + ["--core", CPU, "speed", seconds, ROM])
    link = start(dummy(rt + ["--core", LINK, "poller", seconds]))
    t0 = time.time()
    hottest, slowest = 0, 1e9
    pause = 2 if args.quick else 10
    while emu.poll() is None or link.poll() is None:
        time.sleep(pause)
        t, f = temperature(), clock()
        hottest, slowest = max(hottest, t), min(slowest, f)
        n = round((time.time() - t0) / pause)
        if n % 6 == 0 or n <= 6:
            say("  %5.0f s  %.1f °C  %.0f MHz  %s" % (time.time() - t0, t, f, vc("get_throttled")))
    for q in others:
        if q.poll() is not None:
            say("  FAILED: load ended: " + q.stdout.read())
        q.terminate()
        q.communicate()
        running.remove(q)
    say("  hottest %.1f °C, slowest %.0f MHz, %s" % (hottest, slowest, vc("get_throttled")))
    for title, q in (("emulated CPU", emu), ("GPIO", link)):
        say("  " + title + ":")
        for line in end(q).splitlines():
            say("    " + line)


def work():
    isolated = read("/sys/devices/system/cpu/isolated")
    isolated = isolated in ("2-3", "2,3")
    system()
    for g in glob.glob(GOVERNORS):
        change(g, "performance")
    time.sleep(1)

    say("--- emulator with three threads (test/threads.c)")
    r = subprocess.run([os.path.join(BUILD, "threads"), os.path.join(BUILD, "threads.rom")], capture_output=True, text=True, timeout=120)
    say("  " + r.stdout.rstrip().replace("\n", "\n  "))
    say("--- speed without the brake")
    one("speed", ["--core", CPU, "speed", T, ROM])
    one("speed", ["--core", CPU, "speed", T, ROM], True)
    say("--- clock kept by the brake")
    for mhz in (15, 50, 100, 150, 200):
        one("%d MHz" % mhz, ["--core", CPU, "speed", T / 2, ROM, mhz], True)
    say("--- GPIO registers")
    one("GPIO", dummy(["--core", LINK, "gpio", T]))
    one("GPIO", dummy(["--core", LINK, "gpio", T]), True)
    say("--- order from core %d to core %d and back" % (CPU, LINK))
    one("handover", ["--core", CPU, "handover", T / 4, LINK])
    say("--- pauses: a program that only looks at the clock")
    one("normal priority", ["--core", LINK, "gaps", T])
    one("normal priority", ["--core", LINK, "gaps", T], True)
    one("real-time priority", ["--core", LINK, "--fifo", "gaps", T], True)
    no_limits()
    one("real-time priority without limits", ["--core", LINK, "--fifo", "gaps", T])
    one("real-time priority without limits", ["--core", LINK, "--fifo", "gaps", T], True)
    if not isolated:
        restore([x for x in saved if x not in glob.glob(GOVERNORS)])
    soak(isolated)
    say()
    say("finished")


def main():
    global out
    if os.geteuid():
        sys.exit("please start with sudo")
    if not all(os.path.exists(x) for x in (BENCH, ROM, os.path.join(BUILD, "threads"), os.path.join(BUILD, "threads.rom"))):
        sys.exit("please call 'make bench' first")
    if (os.cpu_count() or 1) < 4:
        sys.exit("four cores are needed")
    if not args.dummy and "Raspberry Pi 4" not in read("/proc/device-tree/model"):
        sys.exit("this is no Raspberry Pi 4 (--dummy for a trial on another computer)")
    name = args.out or os.path.join(os.getcwd(), time.strftime("result-%Y%m%d-%H%M.txt"))
    signal.signal(signal.SIGTERM, lambda *_: sys.exit(1))
    signal.signal(signal.SIGHUP, lambda *_: sys.exit(1))
    with open(name, "w") as out:
        try:
            work()
        except KeyboardInterrupt:
            say("stopped by hand")
        finally:
            for q in running:
                q.kill()
            restore()
            if os.path.exists(os.path.join(BUILD, "load.tmp")):
                os.unlink(os.path.join(BUILD, "load.tmp"))
            if "SUDO_UID" in os.environ:
                os.chown(name, int(os.environ["SUDO_UID"]), int(os.environ["SUDO_GID"]))
    print("\nresult: " + name)


if __name__ == "__main__":
    main()
