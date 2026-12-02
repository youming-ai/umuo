import type { SiteContent } from './types'

/** 한국어 문안. 구조와 제품 정보는 zh-cn.ts를 기준으로 합니다. */
export const ko: SiteContent = {
  seo: {
    title: 'umuo: 보고 쓰고 말하는 모든 순간의 Mac AI 번역',
    description:
      'umuo는 macOS용 AI 번역 앱입니다. ⌃⌃ 선택 영역 번역, 선택 없이 ⌃⌃ 입력 번역, ⌥⌥ 입력란 제자리 교체, ⌥⌘O 스크린샷 번역. 내 API 키(GPT, Claude, Gemini 등)나 로컬 모델을 연결해 쓰며, 완전 무료이며 구독이나 계정도 필요 없습니다. 음성 입력도 지원합니다.',
    ogLocale: 'ko_KR',
  },
  nav: {
    languageLabel: '언어',
    skipToContent: '본문으로 바로가기',
    themeLabel: '테마',
    themeToLight: '라이트 테마로 전환',
    themeToDark: '다크 테마로 전환',
  },
  hero: {
    shortcutBadge: '단축키로 바로 실행',
    title: {
      words: ['보는 것도', '쓰는 것도', '말하는 것도'],
      after: ' 번역',
      label: '보는 것도, 쓰는 것도, 말하는 것도 번역',
    },
    subtitle:
      '선택한 글과 스크린샷을 번역하고, 입력한 글은 바로 바꿉니다. 말한 내용도 번역해 입력할 수 있습니다.',
    providers: '지원 모델 제공업체',
    pauseMotion: '홈 화면 애니메이션 일시 정지',
    resumeMotion: '홈 화면 애니메이션 다시 시작',
    demo: {
      label: '번역 미리보기',
      modes: [
        {
          id: 'write',
          hint: '⌥를 두 번 누르면 제자리에서 바뀌는 걸 다시 볼 수 있어요',
          name: '번개 교체',
          keys: ['⌥', '⌥'],
          before: '책임은 못 져도 설거지는 할게요.',
          beforeLang: 'ko',
          after: 'I won’t take the blame, but I’ll do the dishes.',
          afterLang: 'en',
          note: '같은 입력창에 있을 때만 바꿔요. 중간에 다른 데로 가거나 취소하면 원문은 그대로 둡니다.',
        },
        {
          id: 'read',
          hint: '⌃를 두 번 눌러 선택 번역을 다시 보세요',
          name: '선택 번역',
          keys: ['⌃', '⌃'],
          before: 'This meeting could’ve been a sandwich.',
          beforeLang: 'en',
          after: '이 회의 할 시간에 샌드위치나 먹을걸.',
          afterLang: 'ko',
        },
        {
          id: 'ocr',
          hint: '스크린샷은 Mac에서 ⌥⌘O를 눌러 원하는 곳만 쓱 드래그하면 돼요',
          name: '스크린샷 번역',
          keys: ['⌥', '⌘', 'O'],
          before: 'DO NOT FEED THE PRINTER AFTER MIDNIGHT.',
          beforeLang: 'en',
          after: '자정 이후에는 프린터에게 먹이를 주지 마세요.',
          afterLang: 'ko',
        },
        {
          id: 'speak',
          hint: '오른쪽 ⌘를 눌러 말하고 다시 누르면 바로 번역, 같은 언어로 깔끔히 다듬을 땐 Fn을 누른 채 말하기',
          name: '음성 입력',
          keys: ['오른쪽 ⌘'],
          before: '음, 일단 커피부터 마시고, 그다음 계획 있는 척하자.',
          beforeLang: 'ko',
          after: 'Coffee first. Pretend to have a plan later.',
          afterLang: 'en',
          note: '음성은 내 Mac 안에서만 처리돼요. 처음 한 번만 약 560MB 모델을 받습니다.',
        },
      ],
    },
    platform: {
      offer: '무료 [오픈소스]. 내 API 키나 로컬 모델로 쓰며 계정이 필요 없습니다.',
      requirement: 'macOS 14 이상, Apple Silicon(M 시리즈) 전용',
      actionLabel: 'macOS용 다운로드',
      statusLabel: '프리뷰',
      note: '아직 Apple 공증 전인 프리뷰입니다. 차단되면 「개인정보 보호 및 보안」에서 「그래도 열기」를 누르세요.',
      afterDownload: {
        title: '다운로드를 시작했습니다. 다음 단계:',
        fallback: '시작되지 않았나요? [GitHub Releases에서 받기]',
        steps: [
          '받은 설치 파일을 열고 umuo를 「응용 프로그램」 폴더로 끌어 놓습니다.',
          '처음 열 때 차단되면 「시스템 설정 › 개인정보 보호 및 보안」에서 「그래도 열기」를 누릅니다.',
          '안내에 따라 모델 제공업체를 고르고 API 키를 입력합니다. 선택 번역에는 손쉬운 사용 권한이 필요합니다.',
        ],
      },
    },
  },
}
