"""Setzt icon.png als Symbol in eine Windows-Exportvorlage von Godot (statt rcedit):

  python tools/symbol_exe.py "%APPDATA%/Godot/export_templates/4.4.1.stable/windows_release_x86_64.exe"

Nur auf die Vorlage anwenden, nicht auf das fertige Spiel: dort hängen die Spieldaten hinten dran. Braucht Pillow.
"""
import ctypes
import io
import struct
import sys
from ctypes import wintypes
from pathlib import Path
from PIL import Image

RT_ICON, RT_GROUP_ICON = 3, 14
k = ctypes.WinDLL("kernel32", use_last_error=True)
k.LoadLibraryExW.restype = wintypes.HMODULE
k.LoadLibraryExW.argtypes = [wintypes.LPCWSTR, wintypes.HANDLE, wintypes.DWORD]
k.FreeLibrary.argtypes = [wintypes.HMODULE]
k.BeginUpdateResourceW.restype = wintypes.HANDLE
k.BeginUpdateResourceW.argtypes = [wintypes.LPCWSTR, wintypes.BOOL]
k.UpdateResourceW.argtypes = [wintypes.HANDLE, ctypes.c_void_p, ctypes.c_void_p, wintypes.WORD, ctypes.c_void_p, wintypes.DWORD]
k.EndUpdateResourceW.argtypes = [wintypes.HANDLE, wintypes.BOOL]
NAMEN = ctypes.WINFUNCTYPE(wintypes.BOOL, wintypes.HMODULE, ctypes.c_void_p, ctypes.c_void_p, ctypes.c_void_p)
SPRACHEN = ctypes.WINFUNCTYPE(wintypes.BOOL, wintypes.HMODULE, ctypes.c_void_p, ctypes.c_void_p, wintypes.WORD, ctypes.c_void_p)
k.EnumResourceNamesW.argtypes = [wintypes.HMODULE, ctypes.c_void_p, NAMEN, ctypes.c_void_p]
k.EnumResourceLanguagesW.argtypes = [wintypes.HMODULE, ctypes.c_void_p, ctypes.c_void_p, SPRACHEN, ctypes.c_void_p]


def vorhandene(exe, art):
    """Liste (Name oder Nummer, Sprache) aller Einträge dieser Art"""
    m = k.LoadLibraryExW(exe, None, 2)
    if not m:
        raise ctypes.WinError(ctypes.get_last_error())
    da = []

    def name(_m, _a, n, _l):
        wert = n if (n or 0) >> 16 == 0 else ctypes.wstring_at(n)
        k.EnumResourceLanguagesW(m, art, n, SPRACHEN(lambda _m, _a, _n, s, _l: da.append((wert, s)) or True), None)
        return True
    k.EnumResourceNamesW(m, art, NAMEN(name), None)
    k.FreeLibrary(m)
    return da


def zeiger(n):
    return ctypes.cast(ctypes.c_wchar_p(n), ctypes.c_void_p) if isinstance(n, str) else ctypes.c_void_p(n)


def main():
    exe = str(Path(sys.argv[1]).resolve())
    bild = Image.open(Path(__file__).resolve().parent.parent / "icon.png").convert("RGBA")
    gruppen, alte = vorhandene(exe, RT_GROUP_ICON), vorhandene(exe, RT_ICON)
    print("Symbolgruppen bisher:", gruppen, "| Bilder:", len(alte))
    ziel, sprache = gruppen[0] if gruppen else (1, 1033)
    h = k.BeginUpdateResourceW(exe, False)
    if not h:
        raise ctypes.WinError(ctypes.get_last_error())

    def setze(art, name, sprache_, daten):
        puffer = ctypes.create_string_buffer(daten, len(daten)) if daten else None
        if not k.UpdateResourceW(h, art, zeiger(name), sprache_, puffer, len(daten) if daten else 0):
            raise ctypes.WinError(ctypes.get_last_error())

    for n, s in alte:
        setze(RT_ICON, n, s, None)
    eintraege = b""
    groessen = [16, 24, 32, 48, 64, 128, 256]
    for i, g in enumerate(groessen, 1):
        p = io.BytesIO()
        bild.resize((g, g), Image.LANCZOS).save(p, "PNG")
        setze(RT_ICON, i, sprache, p.getvalue())
        eintraege += struct.pack("<BBBBHHIH", g % 256, g % 256, 0, 0, 1, 32, len(p.getvalue()), i)
    setze(RT_GROUP_ICON, ziel, sprache, struct.pack("<HHH", 0, 1, len(groessen)) + eintraege)
    if not k.EndUpdateResourceW(h, False):
        raise ctypes.WinError(ctypes.get_last_error())
    print("Symbol eingesetzt:", vorhandene(exe, RT_GROUP_ICON), "| Bilder:", len(vorhandene(exe, RT_ICON)))


main()
