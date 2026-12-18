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

_current: subprocess.Popen | None = None


def stop_speaking() -> None:
    """Stop the utterance in progress, if any (no overlapping voices)."""
    global _current
    proc, _current = _current, None
    if proc is not None and proc.poll() is None:
        try:
            proc.terminate()
        except Exception:
            pass


def speak(text: str, voice: str = "", rate: int = 0) -> bool:
    """Speak text aloud; returns True if a speech command was started."""
    global _current
    text = (text or "").strip()[:300]
    if not text:
        return False
    stop_speaking()  # a new reply replaces the old one; never overlap
    try:
        if sys.platform == "darwin":
            cmd = ["say"]
            if voice:
                cmd += ["-v", voice]
            if rate:
                cmd += ["-r", str(rate)]
            # "--" so a reply starting with "-" is spoken, not parsed
            # as a `say` option (e.g. "-o file" would write audio to disk).
            cmd += ["--", text]
            _current = subprocess.Popen(cmd)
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
            _current = p
            return True
        for exe in ("espeak-ng", "espeak"):
            path = shutil.which(exe)
            if path:
                cmd = [path]
                # "Yuna" is a macOS voice name; espeak wants a language.
                linux_voice = "ko" if voice.lower() == "yuna" else voice
                if linux_voice:
                    cmd += ["-v", linux_voice]
                cmd += ["--", text]
                _current = subprocess.Popen(cmd)
                return True
    except Exception:
        return False
    return False


def tts_enabled(cfg) -> bool:
    env = os.environ.get("FREEFALL_TTS", "")
    if env:
        return env not in ("0", "false", "off")
    return bool(getattr(cfg, "tts", False))
