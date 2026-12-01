"""Targeted child-window click, only on the calling test's private desktop.

Never activates a desktop/window or uses global pointer injection.
"""
import ctypes as C
from ctypes import wintypes as W
import json
import sys


def main():
    parent, expected_pid, x, y, left, top, width, height = map(int, sys.argv[1:])
    u = C.WinDLL("user32", use_last_error=True)
    k = C.WinDLL("kernel32", use_last_error=True)
    u.GetWindowThreadProcessId.argtypes = [W.HWND, C.POINTER(W.DWORD)]
    u.GetWindowThreadProcessId.restype = W.DWORD
    u.GetThreadDesktop.argtypes = [W.DWORD]; u.GetThreadDesktop.restype = W.HANDLE
    u.GetUserObjectInformationW.argtypes = [W.HANDLE, C.c_int, C.c_void_p, W.DWORD, C.POINTER(W.DWORD)]
    u.GetClassNameW.argtypes = [W.HWND, W.LPWSTR, C.c_int]
    u.GetWindowRect.argtypes = [W.HWND, C.POINTER(W.RECT)]
    u.GetClientRect.argtypes = [W.HWND, C.POINTER(W.RECT)]
    u.ClientToScreen.argtypes = [W.HWND, C.POINTER(W.POINT)]
    u.ScreenToClient.argtypes = [W.HWND, C.POINTER(W.POINT)]
    u.PostMessageW.argtypes = [W.HWND, W.UINT, W.WPARAM, W.LPARAM]
    callback_type = C.WINFUNCTYPE(W.BOOL, W.HWND, W.LPARAM)
    u.EnumChildWindows.argtypes = [W.HWND, callback_type, W.LPARAM]
    pid = W.DWORD(); thread = u.GetWindowThreadProcessId(parent, C.byref(pid))
    if pid.value != expected_pid:
        raise RuntimeError("Target is not the owned Godot test process")
    def desktop_name(thread_id):
        value = C.create_unicode_buffer(256); length = W.DWORD()
        if not u.GetUserObjectInformationW(u.GetThreadDesktop(thread_id), 2, value, C.sizeof(value), C.byref(length)):
            raise C.WinError(C.get_last_error())
        return value.value
    desktop = desktop_name(thread)
    if desktop.lower() == "default" or desktop != desktop_name(k.GetCurrentThreadId()):
        raise RuntimeError("Native pointer checks require the same non-default private desktop")
    windows = []
    @callback_type
    def visit(hwnd, _):
        name = C.create_unicode_buffer(256); u.GetClassNameW(hwnd, name, len(name))
        rect = W.RECT(); u.GetWindowRect(hwnd, C.byref(rect))
        windows.append({"hwnd": int(hwnd), "class": name.value, "rect": [rect.left, rect.top, rect.right, rect.bottom]})
        return True
    u.EnumChildWindows(parent, visit, 0)
    client = W.RECT(); u.GetClientRect(parent, C.byref(client))
    offset = W.POINT(); u.ClientToScreen(parent, C.byref(offset))
    x += offset.x; y += offset.y
    left += offset.x; top += offset.y
    target = next((w for w in windows if w["class"] == "Chrome_RenderWidgetHostHWND"
                   and w["rect"][0] <= x < w["rect"][2] and w["rect"][1] <= y < w["rect"][3]), None)
    if target is None:
        print(json.dumps({"clicked": False, "windows": windows, "desktop": desktop})); return 1
    client_rect = [offset.x, offset.y, offset.x + client.right, offset.y + client.bottom]
    expected_rect = [left, top, left + width, top + height]
    fits = (target["rect"][0] >= client_rect[0] and target["rect"][1] >= client_rect[1]
            and target["rect"][2] <= client_rect[2] and target["rect"][3] <= client_rect[3])
    aligns = all(abs(a - b) <= 2 for a, b in zip(target["rect"], expected_rect))
    point = W.POINT(x, y); u.ScreenToClient(target["hwnd"], C.byref(point))
    position = (point.x & 65535) | ((point.y & 65535) << 16)
    for message, flags in ((0x0200, 0), (0x0201, 1), (0x0202, 0)):
        if not u.PostMessageW(target["hwnd"], message, flags, position):
            raise C.WinError(C.get_last_error())
    print(json.dumps({"clicked": True, "target": target, "desktop": desktop,
                      "parent_client": client_rect, "expected": expected_rect,
                      "fits": fits, "aligned": aligns}))
    return 0 if fits and aligns else 1


if __name__ == "__main__":
    raise SystemExit(main())
