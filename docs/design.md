# OpenClaw Gateway Lifecycle — Design Notes

## 문제

OpenClaw Gateway (`ai.openclaw.gateway`)가 macOS launchd에 의해 항상 상주 프로세스로 실행됨.
`openclaw`를 쓸 때만 gateway가 필요하므로, 불필요한 상주 프로세스를 제거.

## 접근 방법

launchd의 자동 시작 대신, `openclaw` CLI 실행을 감지해 gateway의 생명주기를 제어하는 **wrapper 스크립트**를 `~/.local/bin/openclaw`에 배치.

`~/.local/bin`이 PATH에서 nvm bin보다 앞에 있으므로 wrapper가 자동으로 우선 적용됨.

## 동작 흐름

```
openclaw tui  (wrapper 실행)
  │
  ├─ gateway_running() 확인
  │    ├─ PID 파일 존재 & 프로세스 살아있음 → 이미 실행 중
  │    └─ 없음 → gateway 시작 & PID 파일 저장
  │
  ├─ ~/.openclaw/gateway-refs/$$ 세션 파일 생성
  │
  ├─ trap cleanup EXIT 등록
  │
  └─ 실제 openclaw 실행 (tui, agent, health, ...)
       │
       └─ 종료 시 cleanup() 호출
            ├─ 세션 파일 삭제
            ├─ gateway-refs 남은 수 확인
            └─ 0개 → gateway PID kill + pkill -x openclaw-gateway
```

## 복수 세션 처리 (ref counting)

각 wrapper 호출은 별도 프로세스이므로 `$$`가 고유함.
`~/.openclaw/gateway-refs/` 디렉토리의 파일 수로 활성 세션 수를 추적.

```
Session A: touch gateway-refs/1001  →  gateway 시작
Session B: touch gateway-refs/1042  →  gateway 이미 실행 중, 유지
Session B 종료: rm gateway-refs/1042  →  refs=1, gateway 유지
Session A 종료: rm gateway-refs/1001  →  refs=0, gateway 종료
```

## Gateway 종료 신뢰성

Node.js 프로세스가 시작 직후에는 `node`라는 이름을 가지다가 잠시 후 `openclaw-gateway`로 이름을 바꿈.
`pkill -x openclaw-gateway`만 사용하면 이름 변경 전에 cleanup이 실행될 경우 kill 실패.

**해결책**: gateway 시작 시 PID를 `~/.openclaw/gateway-wrapper.pid`에 저장.
cleanup에서 PID로 직접 kill → 프로세스 이름과 무관하게 신뢰성 있게 종료.

## launchd 서비스 상태

원래 `~/Library/LaunchAgents/ai.openclaw.gateway.plist`로 등록된 launchd 서비스를 비활성화:
```
launchctl disable gui/<uid>/ai.openclaw.gateway
```
plist 파일은 참조용으로 `launchd/` 디렉토리에 보관.

## 파일 구조

```
~/.local/bin/openclaw          ← wrapper (PATH 최우선)
~/.openclaw/gateway-refs/      ← 세션 ref 파일들 (PID 이름)
~/.openclaw/gateway-wrapper.pid ← 현재 gateway PID
~/.openclaw/logs/gateway.log   ← gateway stdout
~/.openclaw/logs/gateway.err.log ← gateway stderr
~/Library/LaunchAgents/ai.openclaw.gateway.plist ← 비활성화된 launchd 서비스
```
