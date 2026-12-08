import type { SiteContent } from './types'

/** 한국어 문안. 구조와 제품 정보는 zh-cn.ts를 기준으로 합니다. */
export const ko: SiteContent = {
  seo: {
    title: 'umuo: 보고, 쓰고, 말하는 모든 순간을 위한 Mac AI 번역',
    description:
      'umuo는 macOS용 AI 번역 앱입니다. ⌥D 선택 영역 번역, ⌥A 입력 번역, ⇧⇧ 입력란 제자리 교체, ⌥S 스크린샷 번역. 내 API 키(GPT, Claude, Gemini 등)나 로컬 모델을 연결해 쓰며, 완전 무료이며 구독이나 계정도 필요 없습니다. Fn을 누른 채 말하고 떼면 번역이 입력됩니다.',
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
      '선택한 텍스트와 스크린샷을 번역하세요. 입력한 글을 그 자리에서 번역문으로 바꾸거나, 말한 내용을 번역해 바로 입력할 수 있습니다.',
    providers: '지원하는 모델 제공업체',
    pauseMotion: '홈 화면 애니메이션 일시 정지',
    resumeMotion: '홈 화면 애니메이션 다시 시작',
    demo: {
      label: '번역 미리보기',
      modes: [
        {
          id: 'write',
          hint: '⇧를 두 번 눌러 교체 데모를 다시 보세요.',
          name: '번개 교체',
          keys: ['⇧', '⇧'],
          before: '책임은 못 져도 설거지는 할게요.',
          beforeLang: 'ko',
          after: 'I won’t take the blame, but I’ll do the dishes.',
          afterLang: 'en',
          note: '같은 입력란에 있을 때만 원문을 번역문으로 바꿉니다. 다른 곳으로 이동하거나 취소하면 원문이 그대로 남습니다.',
        },
        {
          id: 'read',
          hint: '⌥D를 눌러 선택 번역 데모를 다시 보세요.',
          name: '선택 번역',
          keys: ['⌥', 'D'],
          before: 'This meeting could’ve been a sandwich.',
          beforeLang: 'en',
          after: '이 회의 할 시간에 샌드위치나 먹을걸.',
          afterLang: 'ko',
        },
        {
          id: 'ocr',
          hint: 'Mac에서 ⌥S를 누른 다음 번역할 영역을 드래그해 선택하세요.',
          name: '스크린샷 번역',
          keys: ['⌥', 'S'],
          before: 'DO NOT FEED THE PRINTER AFTER MIDNIGHT.',
          beforeLang: 'en',
          after: '자정 이후에는 프린터에게 먹이를 주지 마세요.',
          afterLang: 'ko',
        },
        {
          id: 'speak',
          hint: 'Fn을 누른 채 말하세요. 키를 떼면 번역문이 입력됩니다.',
          name: '음성 입력',
          keys: ['Fn'],
          before: '음, 일단 커피부터 마시고, 그다음 계획 있는 척하자.',
          beforeLang: 'ko',
          after: 'Coffee first. Pretend to have a plan later.',
          afterLang: 'en',
          note: '음성은 Mac에서 텍스트로 변환됩니다. 처음 사용할 때 약 590 MB의 음성 모델을 다운로드합니다.',
        },
      ],
    },
    platform: {
      offer: '무료 [오픈소스] 앱입니다. 계정 없이 내 API 키나 로컬 모델로 사용할 수 있습니다.',
      requirement: 'macOS 14 이상, Apple Silicon(M 시리즈) 전용',
      actionLabel: 'macOS용 다운로드',
      statusLabel: '프리뷰',
      note: '아직 Apple 공증 전인 프리뷰입니다. 차단되면 「개인정보 보호 및 보안」에서 「그래도 열기」를 누르세요.',
      afterDownload: {
        title: '다운로드를 시작했습니다. 다음 단계:',
        fallback: '시작되지 않았나요? [GitHub Releases에서 받기]',
        steps: [
          '다운로드한 디스크 이미지를 열고 umuo를 ‘응용 프로그램’ 폴더로 드래그하세요.',
          '처음 열 때 차단되면 「시스템 설정 › 개인정보 보호 및 보안」에서 「그래도 열기」를 누릅니다.',
          '안내에 따라 모델 제공업체의 API 키를 입력하거나 로컬 모델을 연결하세요. 선택한 텍스트를 번역하려면 손쉬운 사용 권한이 필요합니다.',
        ],
      },
    },
  },
}
