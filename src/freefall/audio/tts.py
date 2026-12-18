"""Text-to-speech replies (Korean edition).

Uses the operating system's built-in voice, so no API key or network is
needed: macOS `say` (Korean voice by default), Windows PowerShell
SpeechSynthesizer, Linux `espeak-ng`/`espeak` when present.
On by default in the Korean edition; turn off with `tts = false`
in freefall.toml (or FREEFALL_TTS=0).
"""

from __future__ import annotations

import os
import shutil
import subprocess
import sys


def speak(text: str, voice: str = "", rate: int = 0) -> bool:
    """Speak text aloud; returns True if a speech command was started."""
    text = (text or "").strip()[:300]
    if not text:
        return False
    try:
        if sys.platform == "darwin":
            cmd = ["say"]
            if voice:
                cmd += ["-v", voice]
            if rate:
                cmd += ["-r", str(rate)]
            cmd.append(text)
            subprocess.Popen(cmd)
            return True
        if sys.platform == "win32":
            script = (
                "Add-Type -AssemblyName System.Speech; "
                "$s = New-Object System.Speech.Synthesis.SpeechSynthesizer; "
                "$s.Speak([Console]::In.ReadToEnd())"
            )
            p = subprocess.Popen(
                ["powershell", "-NoProfile", "-Command", script],
                stdin=subprocess.PIPE,
            )
            p.stdin.write(text.encode("utf-8"))
            p.stdin.close()
            return True
        for exe in ("espeak-ng", "espeak"):
            path = shutil.which(exe)
            if path:
                cmd = [path]
                if voice:
                    cmd += ["-v", voice]
                cmd.append(text)
                subprocess.Popen(cmd)
                return True
    except Exception:
        return False
    return False


def tts_enabled(cfg) -> bool:
    env = os.environ.get("FREEFALL_TTS", "")
    if env:
        return env not in ("0", "false", "off")
    return bool(getattr(cfg, "tts", False))
