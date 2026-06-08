# agent-switcher-pjt

OpenClaw Gateway 생명주기 자동화 — `openclaw` 실행 시 gateway를 자동으로 시작하고, 모든 세션이 종료되면 gateway도 자동으로 종료.

## 배경

macOS launchd가 `ai.openclaw.gateway`를 항상 상주 프로세스로 실행하도록 설정되어 있었음.
`openclaw`를 사용할 때만 gateway가 필요하므로, launchd 자동 시작을 비활성화하고 wrapper 스크립트로 대체.

## 구조

```
agent-switcher-pjt/
├── scripts/
│   └── openclaw-wrapper.sh   # ~/.local/bin/openclaw 에 설치되는 wrapper
├── launchd/
│   └── ai.openclaw.gateway.plist  # 비활성화된 launchd 서비스 원본
├── docs/
│   └── design.md             # 설계 상세 및 동작 원리
├── install.sh                # 설치 / 제거 스크립트
└── README.md
```

## 설치

```bash
./install.sh          # 설치 (기본값)
./install.sh install  # 명시적 설치
./install.sh uninstall  # 제거 (launchd 서비스 복원)
```

### 설치 내용
1. launchd `ai.openclaw.gateway` 서비스 비활성화
2. `scripts/openclaw-wrapper.sh` → `~/.local/bin/openclaw` 복사

## 동작

| 상황 | 동작 |
|------|------|
| `openclaw tui` 실행 | gateway 없으면 자동 시작 |
| 두 번째 터미널에서 `openclaw` 실행 | gateway 유지, 세션 추가 등록 |
| 마지막 openclaw 세션 종료 | gateway 자동 종료 |
| `openclaw gateway ...` | 래퍼 없이 직접 통과 (재귀 방지) |

## 요구사항

- `~/.local/bin`이 PATH에서 nvm bin 경로보다 앞에 위치해야 함
- Node.js v24.12.0 (nvm 관리)
- OpenClaw 2026.4.9+

## 버전

- `openclawer/0.0.1` — 초기 구현
