"""What differs between Windows and a Mac for dev/check.py and dev/bench/bench.py: where the game is, links, locks and processor time."""
import ctypes, os, subprocess
from pathlib import Path

WINDOWS = os.name == "nt"
STEAM_GAME = (r"D:\SteamLibrary\steamapps\common\Factorio\bin\x64\factorio.exe" if WINDOWS else
              str(Path.home() / "Library/Application Support/Steam/steamapps/common/Factorio/factorio.app/Contents/MacOS/factorio"))
FACTORIO = os.environ.get("FACTORIO_EXE", STEAM_GAME)
READ_DATA = "__PATH__executable__/../../data" if WINDOWS else "__PATH__executable__/../data"
JOBS = 3 if WINDOWS else 2  # games at a time on the whole computer: the Mac has 4 cores and 16 GB
# For subprocess: a game that gives way to other programs.
LOW = {"creationflags": subprocess.BELOW_NORMAL_PRIORITY_CLASS} if WINDOWS else {"preexec_fn": lambda: os.nice(5)}

if WINDOWS:
    import msvcrt
    from ctypes import wintypes
else:
    import fcntl, resource


def make_link(link, target):
    if WINDOWS: subprocess.run(["cmd", "/c", "mklink", "/J", str(link), str(target)], check=True, capture_output=True)
    else: os.symlink(Path(target).resolve(), link, target_is_directory=True)


def drop_link(link):
    """Takes only the link: a real folder with anything in it stays, with an error."""
    if os.path.islink(link): os.unlink(link)
    else: os.rmdir(link)


def try_lock(file):
    """Locks an open file, or raises OSError if another process holds it. The system frees it when the process ends, however it ends."""
    if WINDOWS: msvcrt.locking(file.fileno(), msvcrt.LK_NBLCK, 1)
    else: fcntl.flock(file, fcntl.LOCK_EX | fcntl.LOCK_NB)


def all_time():
    """Seconds of processor time used so far, by all programs together."""
    if WINDOWS:
        idle, kernel, user = _windows_times(ctypes.windll.kernel32.GetSystemTimes, 3)
        return kernel + user - idle  # the kernel's time holds the idle time
    ticks, count = (ctypes.c_uint32 * 4)(), ctypes.c_uint32(4)  # user, system, idle, nice
    lib = ctypes.CDLL(None)
    lib.mach_host_self.restype = ctypes.c_uint32
    if lib.host_statistics(ctypes.c_uint32(lib.mach_host_self()), 3, ticks, ctypes.byref(count)): raise OSError("host_statistics failed")
    return (ticks[0] + ticks[1] + ticks[3]) / os.sysconf("SC_CLK_TCK")


def ended_time():
    """Take this before starting a process, for `own_time` afterwards."""
    if WINDOWS: return 0.0
    used = resource.getrusage(resource.RUSAGE_CHILDREN)
    return used.ru_utime + used.ru_stime


def own_time(process, before):
    """Seconds of processor time that a process used which has ended. On a Mac: all that ended since `before`."""
    if not WINDOWS: return ended_time() - before
    _, _, kernel, user = _windows_times(lambda *at: ctypes.windll.kernel32.GetProcessTimes(wintypes.HANDLE(int(process._handle)), *at), 4)
    return kernel + user


def _windows_times(ask, count):
    times = [wintypes.FILETIME() for _ in range(count)]
    ask(*(ctypes.byref(t) for t in times))
    return [(t.dwHighDateTime << 32 | t.dwLowDateTime) / 1e7 for t in times]
