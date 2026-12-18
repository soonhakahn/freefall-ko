# Freefall 한국어판 (Freefall-KO)

OpenAI Skydive의 오픈소스 대안인 [Freefall](https://github.com/walidboulanouar/freefall)(MIT)을 한국어 사용 환경에 맞게 조정한 버전입니다. 말로 지시하면 화면을 보고 클릭·입력하는 macOS 음성+화면 에이전트입니다.

## 원본과의 차이

- 음성 인식 기본 언어를 한국어로 설정 (`stt_language = "ko"`, `src/freefall/config.py`)
- 한국어 README와 사용법·비용 안내 추가
- 그 외 코드·라이선스(MIT)는 원본 그대로입니다. 원본 저작권 표기를 유지합니다.

## 비용: 정말 무료인가요?

| 구성 | Freefall 자체 | 모델 비용 |
|---|---|---|
| 로컬 모델 (Ollama/LM Studio, 예: qwen3-vl:8b) | 무료 (MIT 오픈소스) | **0원** (내 맥에서 실행) |
| ChatGPT 플랜 + Codex CLI 로그인 | 무료 | 추가 API 비용 없음 (기존 구독료 범위, 사용량 제한 적용) |
| OpenAI/Anthropic/Gemini API 키 | 무료 | **사용량만큼 과금** (화면 프레임+음성이 계속 전송되어 토큰 소모 큼) |
| Demo 모드 | 무료 | 0원 (스크립트 모델, 실제 작업 불가) |

즉 "GPT/Claude를 쓰면 무료"는 절반만 맞습니다. ChatGPT 구독을 Codex CLI 경유로 쓰면 추가 과금은 없지만, API 키 방식은 종량 과금입니다. Claude는 API 키 방식이 기본이라 사용료가 듭니다. 완전 무료는 로컬 모델 구성뿐입니다.

## 사용법

요구 사항: macOS 14 이상, Apple silicon (Intel 맥 미지원). Windows/Linux는 프리뷰.

```bash
git clone https://github.com/soonhakahn/freefall-ko && cd freefall-ko
make app                 # Python 브레인(.venv) + Freefall.app 빌드
open app/build/Freefall.app
```

1. 첫 실행 온보딩에서 권한 3가지(화면 기록, 손쉬운 사용, 입력 모니터링)를 허용합니다.
2. 모델을 고르고 API 키를 붙여 넣습니다(로그인 키체인에 저장). 키가 없으면 Demo로 먼저 시험할 수 있습니다.
3. 드라이런으로 실제 화면에서 계획만 확인합니다(클릭하지 않음).
4. 말하기 단축키(기본 ⌃Space)를 누른 채 한국어로 지시합니다. Esc 두 번이면 즉시 중단, 마우스·키보드를 만지면 일시정지합니다.
5. 모드: Dry-run(계획만), Background(다른 앱 안에서 작업), Drive(직접 조작), Guide(설명·지시만, 조작 없음). 보내기·삭제·결제·비밀번호 입력 전에는 확인을 묻습니다.

로컬 무료 구성:

```bash
# Ollama 설치 후 비전 모델 받기
ollama pull qwen3-vl:8b
# Freefall 설정에서 provider를 ollama:qwen3-vl:8b 로 지정
# 음성을 맥 안에 두려면 Settings > Voice > "Voice stays on this Mac"
```

## 주의

- 화면과 음성이 선택한 모델 제공자에게 전송됩니다(로컬 구성 제외). 회사 내부 자료가 보이는 화면에서는 쓰지 마세요.
- 앱은 아직 Apple Developer ID 서명이 없어 첫 실행 시 시스템 설정에서 "그래도 열기"가 필요합니다.
- 강한 권한(화면 기록·접근성)을 요구하므로, 신뢰할 수 있는 소스에서만 설치하세요.

## 라이선스

MIT. 원본: walidboulanouar/freefall. 이 저장소는 한국어 기본값과 문서만 바꾼 파생본입니다.

## 음성 답변 (TTS)

답변을 맥 내장 음성(한국어 Yuna)으로 소리 내어 말합니다. API 키·네트워크가 필요 없고 기본 켜짐입니다.

- 끄기: `freefall.toml`에 `tts = false` (또는 환경변수 `FREEFALL_TTS=0`)
- 앱 설정의 음성 답변 토글도 켜면 두 음성이 겹칠 수 있으니, 둘 중 하나만 켜세요.
- 새 답변이 오면 이전 음성은 중단되고 새 답변만 말합니다.

## 상시 듣기 (Live 모드, 미리보기)

푸시투토크(⌃Space를 누른 채 말하기)가 불편하면 Live 모드를 쓰세요. ChatGPT Skydive처럼 상시 듣는 연속 대화 방식입니다.

- 켜는 법: 앱 팝오버에서 **Live** 선택
- 동작: 실시간 모델이 계속 듣고, 화면 변화를 보며, 말하는 동안 도구로 행동합니다. 답은 말풍선 문자로 표시됩니다.
- 제공자: `freefall.toml`의 `live_provider` — `gemini-live:<모델>`(기본) 또는 `openai-realtime:<모델>`
- 주의: 켜져 있는 동안 음성과 화면 전체가 Live 모델로 스트리밍됩니다. 회사 내부 화면에서는 쓰지 마세요. 로컬 음성 인식(whisper-local 등)을 켜면 Live 모드는 꺼집니다.
- 안전장치는 동일합니다: 전송·삭제·결제·비밀번호는 확인, Esc 두 번이면 중단.
- 미리보기 기능이라 실제 모델 성능은 아직 측정 중입니다.
