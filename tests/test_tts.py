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
    popen.assert_called_once_with(["say", "-v", "Yuna", "--", "안녕하세요"])


def test_speak_blank_text_is_noop():
    assert tts.speak("  ") is False


def test_speak_dash_text_is_not_an_option(monkeypatch):
    monkeypatch.setattr(tts.sys, "platform", "darwin")
    with mock.patch.object(tts.subprocess, "Popen") as popen:
        assert tts.speak("-o /tmp/x.aiff hello") is True
    assert popen.call_args.args[0][-2:] == ["--", "-o /tmp/x.aiff hello"]


def test_new_reply_stops_previous(monkeypatch):
    monkeypatch.setattr(tts.sys, "platform", "darwin")
    first, second = mock.Mock(), mock.Mock()
    first.poll.return_value = None
    with mock.patch.object(tts.subprocess, "Popen", side_effect=[first, second]):
        assert tts.speak("첫 번째") is True
        assert tts.speak("두 번째") is True
    first.terminate.assert_called_once_with()


def test_linux_maps_yuna_to_korean(monkeypatch):
    monkeypatch.setattr(tts.sys, "platform", "linux")
    monkeypatch.setattr(tts.shutil, "which", lambda exe: "/usr/bin/espeak-ng")
    with mock.patch.object(tts.subprocess, "Popen") as popen:
        assert tts.speak("안녕하세요", voice="Yuna") is True
    popen.assert_called_once_with(["/usr/bin/espeak-ng", "-v", "ko", "--", "안녕하세요"])


def test_cwd_config_cannot_set_tts():
    from freefall.config import CWD_CONFIG_UNTRUSTED

    assert {"tts", "tts_voice", "tts_rate"} <= CWD_CONFIG_UNTRUSTED
