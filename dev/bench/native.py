"""Where the time goes inside the game, from samples of its call stack.

The game ships its symbols (bin/x64/factorio.pdb). A process that we started is stopped a thousand times a second for a few
microseconds, while its registers and its stack are copied. Who called whom is worked out afterwards, from the tables that every
64-bit Windows program has for that, and dbghelp.dll, a part of Windows, gives the names.

  run = Samples(subprocess.Popen(...)); run.take()      until the process ends
  run.stacks()                                          [[address, ...], ...] innermost first
  names(exe, run.base, addresses)                       {address: "Class::function"}

LuaStates also reads which line of which script is running, straight from the memory of the game's Lua, so nothing in the mod or
the game has to be changed or timed for it.
"""
import bisect, ctypes, struct, time
from ctypes import wintypes as w

kernel = ctypes.WinDLL("kernel32", use_last_error=True)
debug = ctypes.WinDLL("dbghelp", use_last_error=True)
U64, POINTER = ctypes.c_uint64, ctypes.c_void_p
SUSPEND_AND_READ, ALL_REGISTERS = 0x4A, 0x10000B
STACK = 48 * 1024  # bytes copied each time


class ThreadEntry(ctypes.Structure):
    _fields_ = [("size", w.DWORD), ("usage", w.DWORD), ("id", w.DWORD), ("process", w.DWORD), ("base", w.LONG), ("delta", w.LONG),
                ("flags", w.DWORD)]


class Region(ctypes.Structure):  # MEMORY_BASIC_INFORMATION
    _fields_ = [("base", U64), ("allocation", U64), ("allowed", w.DWORD), ("pad", w.DWORD), ("size", U64), ("state", w.DWORD),
                ("protect", w.DWORD), ("type", w.DWORD), ("pad2", w.DWORD)]


class Symbol(ctypes.Structure):  # SYMBOL_INFOW
    _fields_ = [("size_of", w.ULONG), ("type", w.ULONG), ("reserved", U64 * 2), ("index", w.ULONG), ("size", w.ULONG),
                ("base", U64), ("flags", w.ULONG), ("value", U64), ("address", U64), ("register", w.ULONG), ("scope", w.ULONG),
                ("tag", w.ULONG), ("name_len", w.ULONG), ("max_len", w.ULONG), ("name", ctypes.c_wchar * 1024)]


for lib, name, result, arguments in (
    (kernel, "OpenThread", w.HANDLE, [w.DWORD, w.BOOL, w.DWORD]),
    (kernel, "SuspendThread", w.DWORD, [w.HANDLE]),
    (kernel, "ResumeThread", w.DWORD, [w.HANDLE]),
    (kernel, "GetThreadContext", w.BOOL, [w.HANDLE, POINTER]),
    (kernel, "CreateToolhelp32Snapshot", w.HANDLE, [w.DWORD, w.DWORD]),
    (kernel, "Thread32First", w.BOOL, [w.HANDLE, POINTER]),
    (kernel, "Thread32Next", w.BOOL, [w.HANDLE, POINTER]),
    (kernel, "CloseHandle", w.BOOL, [w.HANDLE]),
    (kernel, "GetThreadTimes", w.BOOL, [w.HANDLE] + [ctypes.POINTER(w.FILETIME)] * 4),
    (kernel, "ReadProcessMemory", w.BOOL, [w.HANDLE, U64, POINTER, ctypes.c_size_t, POINTER]),
    (kernel, "VirtualQueryEx", ctypes.c_size_t, [w.HANDLE, U64, POINTER, ctypes.c_size_t]),
    (kernel, "K32EnumProcessModulesEx", w.BOOL, [w.HANDLE, POINTER, w.DWORD, POINTER, w.DWORD]),
    (debug, "SymSetOptions", w.DWORD, [w.DWORD]),
    (debug, "SymInitializeW", w.BOOL, [w.HANDLE, w.LPCWSTR, w.BOOL]),
    (debug, "SymCleanup", w.BOOL, [w.HANDLE]),
    (debug, "SymLoadModuleExW", U64, [w.HANDLE, w.HANDLE, w.LPCWSTR, w.LPCWSTR, U64, w.DWORD, POINTER, w.DWORD]),
    (debug, "SymFromAddrW", w.BOOL, [w.HANDLE, U64, POINTER, POINTER]),
):
    function = getattr(lib, name)
    function.restype, function.argtypes = result, arguments


def threads_of(process_id):
    snapshot, entry, found = kernel.CreateToolhelp32Snapshot(0x4, 0), ThreadEntry(), []
    entry.size = ctypes.sizeof(entry)
    more = kernel.Thread32First(snapshot, ctypes.byref(entry))
    while more:
        if entry.process == process_id: found.append(entry.id)
        more = kernel.Thread32Next(snapshot, ctypes.byref(entry))
    kernel.CloseHandle(snapshot)
    return found


def time_of(thread):
    times = [w.FILETIME() for _ in range(4)]
    kernel.GetThreadTimes(thread, *map(ctypes.byref, times))
    return sum(t.dwHighDateTime << 32 | t.dwLowDateTime for t in times[2:])


class Module:
    """A program or library in the process: its code, and for each function how much it puts on the stack."""
    def __init__(self, read, base):
        self.base = base
        head = read(base, 4096)
        pe = struct.unpack_from("<I", head, 0x3C)[0]
        self.size = struct.unpack_from("<I", head, pe + 24 + 56)[0]
        at, length = struct.unpack_from("<II", head, pe + 24 + 112 + 3 * 8)
        table = read(base + at, length) if length else b""
        self.functions = [f for f in struct.iter_unpack("<III", table[:len(table) // 12 * 12]) if f[0]]
        self.starts, self.known = [f[0] for f in self.functions], {}
        infos = [f[2] for f in self.functions] or [0]  # all of them now, as the process may be gone when they are needed
        self.first = min(infos)
        self.infos = read(base + self.first, max(infos) - self.first + 1024) if table else b""

    def unwinding(self, at):
        """(how far into the function, its unwind data) or None for a function that leaves the stack alone."""
        i = bisect.bisect_right(self.starts, at) - 1
        if i < 0 or at >= self.functions[i][1]: return None
        start, _, info = self.functions[i]
        return at - start, self.data(info)

    def data(self, info):
        if info not in self.known:
            head = self.infos[info - self.first:][:4]
            if len(head) < 4: return None
            count, more = head[2], head[0] >> 3
            codes = self.infos[info - self.first + 4:][:count * 2 + 16]
            follows = None
            if more & 4:  # goes on in the data of another part of the function
                follows = struct.unpack_from("<III", codes, (count + 1) // 2 * 4)[2]
            self.known[info] = head[1], struct.unpack_from(f"<{count}H", codes), head[3] & 15, (head[3] >> 4) * 16, follows
        return self.known[info]


class Samples:
    def __init__(self, process, wait=0.0):
        """wait: seconds before the first sample, while the game loads."""
        self.process, self.handle = process, w.HANDLE(int(process._handle))
        time.sleep(wait)
        many, needed = (POINTER * 512)(), w.DWORD()
        if not kernel.K32EnumProcessModulesEx(self.handle, many, ctypes.sizeof(many), ctypes.byref(needed), 3):
            raise ctypes.WinError(ctypes.get_last_error())
        self.modules = [Module(self.read, base) for base in many[:needed.value // 8]]
        self.base = self.modules[0].base
        self.modules.sort(key=lambda m: m.base)
        self.bases = [m.base for m in self.modules]
        self.threads = [kernel.OpenThread(SUSPEND_AND_READ, False, one) for one in threads_of(process.pid)]
        before = [time_of(thread) for thread in self.threads]
        time.sleep(0.2)
        self.thread = max(zip(self.threads, before), key=lambda pair: time_of(pair[0]) - pair[1])[0]
        self.taken = []  # (registers, stack, whatever extra gave)

    def read(self, address, size):
        data = ctypes.create_string_buffer(size)
        got = ctypes.c_size_t()
        kernel.ReadProcessMemory(self.handle, address, data, size, ctypes.byref(got))
        return data.raw[:got.value]

    def take(self, every=0.001, extra=None, after=None):
        """Samples the busiest thread until the process ends. extra(): what else to read while the thread stands still.
        after(registers, stack, what extra returned): called when it goes on."""
        space = ctypes.create_string_buffer(1232 + 16)
        context = (ctypes.addressof(space) + 15) & ~15
        flags = w.DWORD.from_address(context + 0x30)
        registers = (U64 * 17).from_address(context + 0x78)  # rax rcx rdx rbx rsp rbp rsi rdi r8 to r15, rip
        stack, got, end = ctypes.create_string_buffer(STACK), ctypes.c_size_t(), 0
        while self.process.poll() is None:
            until = time.perf_counter() + every
            if kernel.SuspendThread(self.thread) == 0xFFFFFFFF: break
            flags.value = ALL_REGISTERS
            more = None
            if kernel.GetThreadContext(self.thread, context):
                top = registers[4]
                if not end - (1 << 24) < top < end:
                    region = Region()
                    kernel.VirtualQueryEx(self.handle, top, ctypes.byref(region), ctypes.sizeof(region))
                    end = region.base + region.size
                kernel.ReadProcessMemory(self.handle, top, stack, min(STACK, end - top), ctypes.byref(got))
                if extra: more = extra()
            kernel.ResumeThread(self.thread)
            self.taken.append((tuple(registers), ctypes.string_at(stack, got.value), more))
            if after: after(*self.taken[-1])
            while time.perf_counter() < until: time.sleep(0)
        for one in self.threads: kernel.CloseHandle(one)
        return self

    def stacks(self): return [self.calls(registers, stack) for registers, stack, _ in self.taken]

    def calls(self, registers, stack, depth=100):
        """The addresses the thread was at, innermost first. """
        r, bottom, found = list(registers[:16]), registers[4], []
        at = registers[16]
        def word(address):
            offset = address - bottom
            return struct.unpack_from("<Q", stack, offset)[0] if 0 <= offset <= len(stack) - 8 else 0
        while at and len(found) < depth:
            found.append(at)
            i = bisect.bisect_right(self.bases, at) - 1
            if i < 0 or at >= self.bases[i] + self.modules[i].size: break
            module = self.modules[i]
            part = module.unwinding(at - self.bases[i])
            if part:
                into, data = part
                while data:
                    prolog, codes, frame, frame_offset, follows = data
                    base = r[frame] - frame_offset if frame and into >= prolog else r[4]
                    n = 0
                    while n < len(codes):
                        code = codes[n]
                        after, what, info = code & 255, code >> 8 & 15, code >> 12
                        slots = {1: 3 if info else 2, 4: 2, 5: 3, 8: 2, 9: 3}.get(what, 1)
                        if into >= after:
                            if what == 0: r[info] = word(r[4]); r[4] += 8
                            elif what == 1: r[4] += codes[n + 1] | codes[n + 2] << 16 if info else codes[n + 1] * 8
                            elif what == 2: r[4] += info * 8 + 8
                            elif what == 3: r[4] = r[frame] - frame_offset
                            elif what == 4: r[info] = word(base + codes[n + 1] * 8)
                            elif what == 5: r[info] = word(base + (codes[n + 1] | codes[n + 2] << 16))
                        n += slots
                    into = 1 << 30
                    data = module.data(follows) if follows else None
            at = word(r[4])
            r[4] += 8
        return found


class LuaStates:
    """What the scripts are doing at a sample: for each mod at work its Lua calls, innermost first, as (file, line, first line of
    the function), or as the address of a function of the game that Lua called.

    Offsets are those of Factorio 2.1.28, from the symbols: lua_State, CallInfo, LClosure, Proto and TString."""
    THREAD, LUA_CLOSURE, C_CLOSURE, C_FUNCTION = 8, 6 | 64, 6 | 32 | 64, 6 | 16

    def __init__(self, samples):
        self.samples, self.states, self.known, self.not_states = samples, [], {}, set()

    def numbers(self, address, form):
        data = self.samples.read(address, struct.calcsize(form))
        return struct.unpack(form, data) if len(data) == struct.calcsize(form) else (0,) * len(struct.unpack(form, bytes(struct.calcsize(form))))

    def find(self, stack):
        """Looks for states of Lua in a copy of the stack: a state knows the shared part, and that knows its main state."""
        for (value,) in set(struct.iter_unpack("<Q", stack[:len(stack) & ~7])):
            if value & 7 or not 1 << 16 < value < 1 << 47 or value in self.not_states or value in self.states: continue
            kind, shared = self.numbers(value + 16, "<B15xQ")
            if kind == self.THREAD and shared and self.numbers(shared + 272, "<Q")[0] == value: self.states.append(value)
            else: self.not_states.add(value)

    def function(self, proto):
        if proto not in self.known:
            code, _, lines = self.numbers(proto + 32, "<QQQ")
            source, = self.numbers(proto + 80, "<Q")
            size, first = self.numbers(proto + 100, "<i8xi")
            length, = self.numbers(source + 24, "<Q")
            file = self.samples.read(source + 32, min(length, 200)).decode("utf8", "replace")
            data = self.samples.read(lines, size * 4)
            self.known[proto] = file, first, code, struct.unpack(f"<{len(data) // 4}i", data)
        return self.known[proto]

    def __call__(self):
        """To be read while the thread stands still."""
        found = []
        for state in self.states:
            call, = self.numbers(state + 40, "<Q")
            calls = []
            while call and call != state + 136 and len(calls) < 40:
                func, _, before, _, _, _, _, _, saved = self.numbers(call, "<QQQQiB3xQQQ")
                value, kind = self.numbers(func, "<Qi")
                if kind == self.LUA_CLOSURE:
                    proto, = self.numbers(value + 32, "<Q")
                    file, first, code, lines = self.function(proto)
                    at = (saved - code) // 4 - 1
                    calls.append((file, lines[at] if 0 <= at < len(lines) else first, first))
                elif kind == self.C_CLOSURE: calls.append(self.numbers(value + 32, "<Q")[0])
                elif kind == self.C_FUNCTION: calls.append(value)
                call = before
            if calls: found.append(calls)
        return found


def names(exe, base, addresses):
    """{address: function}, for return addresses the function they return to."""
    own = w.HANDLE(0x50F7)  # any number will do when no process is read
    debug.SymSetOptions(0x2)  # plain names
    if not debug.SymInitializeW(own, str(exe).replace("/", "\\").rsplit("\\", 1)[0], False): raise ctypes.WinError(ctypes.get_last_error())
    if not debug.SymLoadModuleExW(own, None, str(exe), None, base, 0, None, 0): raise ctypes.WinError(ctypes.get_last_error())
    found, symbol, off = {}, Symbol(), U64()
    symbol.size_of, symbol.max_len = Symbol.name.offset + 4, 1023
    for address in set(addresses):
        # A call may be the last thing a function does, and then its return address is the next function's.
        ok = debug.SymFromAddrW(own, address - 1, ctypes.byref(off), ctypes.byref(symbol))
        found[address] = symbol.name if ok else "(outside the game)"
    debug.SymCleanup(own)
    return found
