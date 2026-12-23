# umuo

<div align="center">

**macOS 번역·음성 입력 도구 · 오픈소스 · 내 모델 API 키 사용**

macOS 14+ · Apple Silicon · Swift + SwiftUI + AppKit · Rust 공유 코어 · 순수 BYOK · GPL-3.0 오픈소스

[简体中文](../../README.md) · [English](README.en.md) · [繁體中文](README.zh-TW.md) · [日本語](README.ja.md) · **한국어** · [Français](README.fr.md) · [Deutsch](README.de.md) · [Español](README.es.md) · [Tiếng Việt](README.vi.md)

[공식 웹사이트](https://umuo.app) · [다운로드(Apple Silicon)](https://umuo.app/download/macos) · [모든 버전](https://github.com/youming-ai/umuo/releases) · [기여 가이드](../../CONTRIBUTING.md)

[![Release](https://img.shields.io/github/v/release/youming-ai/umuo?label=release)](https://github.com/youming-ai/umuo/releases/latest)
[![CI](https://github.com/youming-ai/umuo/actions/workflows/ci.yml/badge.svg)](https://github.com/youming-ai/umuo/actions/workflows/ci.yml)
[![License: GPL v3](https://img.shields.io/badge/License-GPL%20v3-blue.svg)](../../LICENSE)
![Platform](https://img.shields.io/badge/platform-macOS%2014%2B%20%C2%B7%20Apple%20Silicon-lightgrey)

</div>

---

## 기능

| 기능 | 기본 단축키 | 설명 |
| --- | --- | --- |
| 선택 영역 번역 | ⌥D | 텍스트를 선택하면 포인터 옆 패널에 번역이 표시됩니다 |
| 번개 교체 | ⇧⇧ | 입력란의 텍스트를 번역으로 바로 바꿉니다 |
| 입력 번역 | ⌥A | 작은 창에 입력해 번역하고, 복사하거나 원래 앱에 붙여 넣습니다 |
| 스크린샷 번역 | ⌥S | 화면 영역을 선택하면 Apple Vision이 Mac에서 글자를 인식하고 umuo가 번역합니다 |
| 음성 입력 | Fn 누르고 있기 | Fn을 누른 채 말하고 떼면 대상 언어로 번역해 원래 입력란에 넣습니다 |

단축키는 모두 「설정」에서 바꿀 수 있습니다. umuo는 7일 동안 무료로 체험할 수 있고, 이후에는 US$9를 한 번만 내면 Mac 3대까지 쓸 수 있습니다. 유료 버전이 나오기 전에 umuo를 설치한 Mac에서는 계속 무료로 쓸 수 있습니다. 소스에서 직접 빌드할 수도 있습니다. 모델은 내 API 키로 사용하며, 유료 모델 사용료는 공급자가 직접 청구합니다.

## 설치

Apple Silicon Mac(macOS 14 이상)에서 [설치 파일을 내려받아](https://umuo.app/download/macos) `umuo-v<버전>.dmg`를 열고 umuo를 「응용 프로그램」으로 끌어 놓으세요.

설치 파일은 Apple 공증을 받아 바로 열 수 있습니다. 이후 업데이트는 앱 안에서 할 수 있습니다.

업데이트할 때마다 macOS가 새 버전이 저장된 키를 읽도록 한 번 허용을 요청합니다. 키는 그대로 있으니 다시 입력할 필요 없이 시스템 대화상자에서 「항상 허용」을 선택하세요.

## 시작하기

1. umuo를 열고 「설정 › 엔진」에서 공급자를 고른 뒤 API 키를 저장합니다. 로컬 모델은 엔드포인트와 모델 이름을 입력합니다.
2. 안내에 따라 권한을 허용합니다: **손쉬운 사용**(텍스트 읽기와 써넣기), **입력 모니터링**(Shift 두 번 누르기, Fn 길게 누르기). 스크린샷 번역에는 **화면 기록**, 음성에는 **마이크**도 필요합니다.
3. 아무 앱에서나 텍스트를 선택하고 Option+D(⌥D)를 누릅니다.

음성을 처음 쓸 때 Hugging Face에서 로컬 받아쓰기 모델을 내려받습니다.

[PopClip](https://www.popclip.app/)(2024.12 이상)이 있으면 `open scripts/popclip/umuo.popclipext`를 실행해 확장을 설치하세요. 텍스트를 선택한 뒤 umuo 아이콘을 누르면 번역됩니다.

## 개인정보

- 모델 API 키는 시스템 키체인에만 저장됩니다. 요청은 Mac에서 설정한 엔드포인트로 바로 전송되며, umuo 서버는 내용도 키도 받지 않습니다.
- 음성 녹음은 Mac에서 받아쓰고 끝나는 즉시 삭제하며, 녹음은 업로드되지 않습니다. 번역에는 설정한 텍스트 모델을 쓰므로, 클라우드 모델을 쓰면 받아쓴 텍스트가 해당 공급자에게 전송됩니다.
- 번역 기록은 Mac에 저장되며 검색, 삭제, 보존 기간 설정, 완전히 끄기가 가능합니다.
- 콘텐츠 원격 측정은 기본적으로 꺼져 있습니다.

## 소스에서 빌드

Apple Silicon Mac, macOS 14 이상, Xcode 26(또는 macOS 26 SDK가 포함된 Command Line Tools), [rustup](https://rustup.rs), [Bun](https://bun.sh)이 필요합니다. 버전은 `rust-toolchain.toml`과 `package.json`을 따릅니다.

```bash
bun install
bun run dev:macos              # 클라이언트를 빌드하고 실행(개발 빌드는 기본적으로 전역 단축키를 등록하지 않음)
bun run dev:macos --hotkeys    # 단축키가 필요할 때. 먼저 다른 umuo 인스턴스를 종료
bun run verify                 # 커밋 전 전체 검사(CI와 동일)
```

다른 명령은 `package.json`을 참고하세요. 코드는 [`apps/macos/`](../../apps/macos/)(네이티브 클라이언트), [`crates/`](../../crates/)(Rust 코어), [`site/`](../../site/README.md)(웹사이트)에 있습니다. 요구 사항, 아키텍처, 릴리스 절차는 [프로젝트 문서](../README.md)를 보세요.

## 기여하기

Issue와 Pull Request를 환영합니다. 절차는 [기여 가이드](../../CONTRIBUTING.md)를 참고하세요. 보안 취약점은 [비공개 신고 채널](../../SECURITY.md)로 알려 주세요.

## 라이선스

[GPL-3.0](../../LICENSE), 저장소 전체(웹사이트 `site/` 포함)에 적용됩니다. 「umuo」 이름과 수달 아이콘은 GPL-3.0 라이선스 대상이 아닙니다. 수정본을 배포할 때는 다른 이름과 아이콘을 사용하세요. 서드파티 구현은 [THIRD_PARTY_NOTICES](../../THIRD_PARTY_NOTICES)에 있습니다.
