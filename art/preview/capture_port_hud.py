"""Capture the restoration port's window and info panel as the game shows them, as capture_biogas.py does.

python art/preview/capture_port_hud.py FOLDER base|space-age     into FOLDER; the two can run side by side

The info panel follows the mouse and the game's own screenshots leave it out. So while nobody uses the
computer, the game's window moves to lie under the pointer, and the panel is copied from the screen.
Needs Pillow.
"""
import ctypes
from ctypes import wintypes
from pathlib import Path
import re
import shutil
import sys
import threading
import time

from PIL import ImageGrab

import capture as base
import capture_biogas as client

SIZE = (1600, 1000)
POINT = (SIZE[0] // 2, SIZE[1] // 2 - 5 * 32)  # the port, five tiles above the player


TOPMOST, NOT_TOPMOST = wintypes.HWND(-1), wintypes.HWND(-2)
KEEP = 0x0001 | 0x0010  # SetWindowPos: no resize, no activation


class LastInput(ctypes.Structure):
    _fields_ = [("size", wintypes.UINT), ("time", wintypes.DWORD)]


def idle_seconds():
    last = LastInput(ctypes.sizeof(LastInput), 0)
    ctypes.windll.user32.GetLastInputInfo(ctypes.byref(last))
    return ((ctypes.windll.kernel32.GetTickCount() - last.time) & 0xFFFFFFFF) / 1000


def port_under_pointer(process, frames):
    """Moves the game's window so that the port lies under the pointer, which itself stays put.
    Only while nobody uses the computer: otherwise a click meant for something else would land in the game."""
    user, found = ctypes.windll.user32, []

    @ctypes.WINFUNCTYPE(wintypes.BOOL, wintypes.HWND, wintypes.LPARAM)
    def look(window, _):
        pid = wintypes.DWORD()
        user.GetWindowThreadProcessId(window, ctypes.byref(pid))
        if pid.value == process.pid and user.IsWindowVisible(window):
            found.append(window)
        return True

    def run():
        told, seen = None, set()
        while process.poll() is None:
            time.sleep(0.2)
            idle = idle_seconds() > 20
            if idle != told:
                print("Nobody at the mouse:", idle, flush=True)
                told = idle
            found.clear()
            user.EnumWindows(look, 0)
            if not idle:  # no longer in the way
                for window in found:
                    user.SetWindowPos(window, NOT_TOPMOST, 0, 0, 0, 0, KEEP | 0x0002)
                continue
            for window in found:
                pointer, corner = wintypes.POINT(), wintypes.POINT(0, 0)
                user.GetCursorPos(ctypes.byref(pointer))
                user.ClientToScreen(window, ctypes.byref(corner))
                dx, dy = pointer.x - POINT[0] - corner.x, pointer.y - POINT[1] - corner.y
                frame = wintypes.RECT()
                user.GetWindowRect(window, ctypes.byref(frame))
                user.SetWindowPos(window, TOPMOST, frame.left + dx, frame.top + dy, 0, 0, KEEP)
                # The script says "Panel <state>" once the port is selected, and holds it for two seconds.
                log = frames.parent / "factorio-current.log"
                for state in re.findall(r"Panel (\S+)", log.read_text(errors="replace") if log.exists() else ""):
                    if state not in seen:
                        seen.add(state)
                        time.sleep(0.5)
                        x, y = corner.x + dx, corner.y + dy
                        ImageGrab.grab((x, y, x + SIZE[0], y + SIZE[1]), all_screens=True).save(frames / f"hud-{state}-panel.png")
    threading.Thread(target=run, daemon=True).start()


if __name__ == "__main__":
    out, space_age = Path(sys.argv[1]), sys.argv[2] == "space-age"
    out.mkdir(parents=True, exist_ok=True)
    profile = "preview-hud-" + sys.argv[2]
    frames = client.film(space_age, "hud-no-seeds-window.png" if space_age else "hud-restored-window.png",
                         base.HERE / "capture_port_hud.lua", profile, "%dx%d" % SIZE,
                         lambda process: port_under_pointer(process, base.ROOT / "dev/profiles" / profile / "script-output"))
    for picture in frames.glob("hud-*.png"):
        shutil.copyfile(picture, out / picture.name)
        print(out / picture.name)
