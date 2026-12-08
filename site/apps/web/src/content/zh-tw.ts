import type { SiteContent } from './types'

/**
 * 繁體中文（台灣）文案。用詞依台灣習慣重寫（軟體、設定、網路、使用者、金鑰、權限），
 * 不是簡體版的逐字轉換。事實依據：docs/PRD.md（v0.5：文字／截圖／語音三項核心，免費、純 BYOK）。
 */
export const zhTw: SiteContent = {
  seo: {
    title: 'umuo — 所見皆可譯 | Mac AI 翻譯軟體',
    description:
      'umuo 是 macOS 上的 AI 翻譯軟體：⌥D 翻譯選取的文字、⌥A 輸入翻譯、⇧⇧ 閃電替換、⌥S 截圖翻譯。接上自己的金鑰（GPT、Claude、Gemini 等）或本機模型即可使用，完全免費，無訂閱、不需帳號。按住 Fn 說話，放開即譯成目標語言寫入。',
    ogLocale: 'zh_TW',
  },
  nav: {
    languageLabel: '語言',
    skipToContent: '跳到主要內容',
    themeLabel: '主題',
    themeToLight: '切換為淺色主題',
    themeToDark: '切換為深色主題',
  },
  hero: {
    shortcutBadge: '按快速鍵即可翻譯',
    title: {
      before: '所',
      words: ['見', '寫', '說'],
      after: '皆可譯',
      label: '看見的、寫下的、說出口的，都能譯',
    },
    subtitle:
      '選取文字或截圖即可翻譯。你可以直接用譯文取代打好的文字，也可以開口說話，讓譯文自動填入。',
    providers: '支援的模型供應商',
    pauseMotion: '暫停首頁動畫',
    resumeMotion: '繼續首頁動畫',
    demo: {
      label: '翻譯預覽',
      modes: [
        {
          id: 'write',
          hint: '連按兩下 ⇧，重播替換示範。',
          name: '閃電替換',
          keys: ['⇧', '⇧'],
          before: '這鍋我不背，但碗我可以洗。',
          beforeLang: 'zh-Hant',
          after: 'I won’t take the blame, but I’ll do the dishes.',
          afterLang: 'en',
          note: '譯文會取代原輸入欄位中的文字。如果切換到別處或取消，原文會保留。',
        },
        {
          id: 'read',
          hint: '按 ⌥D，重播選取文字的翻譯示範。',
          name: '選取文字翻譯',
          keys: ['⌥', 'D'],
          before: 'This meeting could’ve been a sandwich.',
          beforeLang: 'en',
          after: '這場會不如拿去換個三明治。',
          afterLang: 'zh-Hant',
        },
        {
          id: 'ocr',
          hint: '在 Mac 上按 ⌥S，拖曳框選要翻譯的區域。',
          name: '截圖翻譯',
          keys: ['⌥', 'S'],
          before: 'DO NOT FEED THE PRINTER AFTER MIDNIGHT.',
          beforeLang: 'en',
          after: '午夜過後，請勿餵食印表機。',
          afterLang: 'zh-Hant',
        },
        {
          id: 'speak',
          hint: '按住 Fn 說話，放開後自動填入譯文。',
          name: '語音輸入',
          keys: ['Fn'],
          before: '嗯，那個，先喝杯咖啡，再假裝有計畫。',
          beforeLang: 'zh-Hant',
          after: 'Coffee first. Pretend to have a plan later.',
          afterLang: 'en',
          note: '語音會在 Mac 上轉成文字。第一次使用時需下載約 590 MB 的語音模型。',
        },
      ],
    },
    platform: {
      offer: '免費[開源]，使用自己的 API 金鑰或本機模型，不必註冊帳號。',
      requirement: 'macOS 14+，僅支援 Apple Silicon（M 系列晶片）',
      actionLabel: '下載 macOS 版',
      statusLabel: '預覽版',
      note: '預覽版未經 Apple 公證，首次打開若被攔下，到「隱私權與安全性」點「仍要打開」。',
      afterDownload: {
        title: '下載已開始，接下來：',
        fallback: '沒有開始下載？[前往 GitHub Releases]',
        steps: [
          '打開下載的磁碟映像檔，把 umuo 拖到「應用程式」資料夾。',
          '首次打開若被攔下，到「系統設定 › 隱私權與安全性」點「仍要打開」。',
          '依照畫面指示輸入模型供應商的 API 金鑰，或連接本機模型。翻譯選取的文字需授予輔助使用權限。',
        ],
      },
    },
  },
}
