"""TTS replies (Korean edition): default on, toml/env can turn it off."""

from types import SimpleNamespace
from unittest import mock

from freefall.audio import tts


def test_enabled_by_default_from_config():
    assert tts.tts_enabled(SimpleNamespace(tts=True)) is True
    assert tts.tts_enabled(SimpleNamespace(tts=False)) is False
    assert tts.tts_enabled(SimpleNamespace()) is False


def test_env_overrides_config(monkeypatch):
    monkeypatch.setenv("FREEFALL_TTS", "0")
    assert tts.tts_enabled(SimpleNamespace(tts=True)) is False
    monkeypatch.setenv("FREEFALL_TTS", "1")
    assert tts.tts_enabled(SimpleNamespace(tts=False)) is True


def test_speak_uses_macos_say_with_voice(monkeypatch):
    monkeypatch.setattr(tts.sys, "platform", "darwin")
    with mock.patch.object(tts.subprocess, "Popen") as popen:
        assert tts.speak("안녕하세요", voice="Yuna") is True
    popen.assert_called_once_with(["say", "-v", "Yuna", "안녕하세요"])


def test_speak_blank_text_is_noop():
    assert tts.speak("  ") is False
