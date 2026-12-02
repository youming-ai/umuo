import type { SiteContent } from './types'

/**
 * 繁體中文（台灣）文案。用詞依台灣習慣重寫（軟體、設定、網路、使用者、金鑰、權限），
 * 不是簡體版的逐字轉換。事實依據：docs/PRD.md（v0.5：文字／截圖／語音三項核心，免費、純 BYOK）。
 */
export const zhTw: SiteContent = {
  seo: {
    title: 'umuo — 所見皆可譯 | Mac AI 翻譯軟體',
    description:
      'umuo 是 macOS 上的 AI 翻譯軟體：⌃⌃ 劃詞翻譯、沒選文字時 ⌃⌃ 開啟輸入翻譯、⌥⌥ 閃電替換、⌥⌘O 截圖翻譯。接上自己的金鑰（GPT、Claude、Gemini 等）或本機模型即可使用，完全免費，無訂閱、不需帳號。支援語音輸入。',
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
    shortcutBadge: '快速鍵驅動',
    title: {
      before: '所',
      words: ['見', '寫', '說'],
      after: '皆可譯',
      label: '看見的、寫下的、說出口的，都能譯',
    },
    subtitle: '選取文字或截圖，看見的就能譯。寫好的文字可原地替換，說的話可以直接轉成譯文。',
    providers: '支援的模型供應商',
    pauseMotion: '暫停首頁動畫',
    resumeMotion: '繼續首頁動畫',
    demo: {
      label: '翻譯預覽',
      modes: [
        {
          id: 'write',
          hint: '連按兩下 ⌥，再看一次它怎麼原地換掉',
          name: '閃電替換',
          keys: ['⌥', '⌥'],
          before: '這鍋我不背，但碗我可以洗。',
          beforeLang: 'zh-Hant',
          after: 'I won’t take the blame, but I’ll do the dishes.',
          afterLang: 'en',
          note: '還在原來的輸入框裡才替你換；中途切走或取消，原文原封不動。',
        },
        {
          id: 'read',
          hint: '連按兩下 ⌃，再演一次劃詞',
          name: '劃詞翻譯',
          keys: ['⌃', '⌃'],
          before: 'This meeting could’ve been a sandwich.',
          beforeLang: 'en',
          after: '這場會不如拿去換個三明治。',
          afterLang: 'zh-Hant',
        },
        {
          id: 'ocr',
          hint: '截圖沒辦法在網頁上試，裝好在 Mac 按 ⌥⌘O 框一塊就行',
          name: '截圖翻譯',
          keys: ['⌥', '⌘', 'O'],
          before: 'DO NOT FEED THE PRINTER AFTER MIDNIGHT.',
          beforeLang: 'en',
          after: '午夜過後，請勿餵食印表機。',
          afterLang: 'zh-Hant',
        },
        {
          id: 'speak',
          hint: '點按右 ⌘ 開口，說完再點一下就譯好；想把口語順成同一種語言，按住 Fn 說',
          name: '語音輸入',
          keys: ['右⌘'],
          before: '嗯，那個，先喝杯咖啡，再假裝有計畫。',
          beforeLang: 'zh-Hant',
          after: 'Coffee first. Pretend to have a plan later.',
          afterLang: 'en',
          note: '聲音就在本機轉寫，不上傳；第一次用會先下載約 560 MB 的語音模型。',
        },
      ],
    },
    platform: {
      offer: '免費[開源]，接你自己的 API 金鑰或本機模型，無需帳號。',
      requirement: 'macOS 14+，僅支援 Apple Silicon（M 系列晶片）',
      actionLabel: '下載 macOS 版',
      statusLabel: '預覽版',
      note: '預覽版未經 Apple 公證，首次打開若被攔下，到「隱私權與安全性」點「仍要打開」。',
      afterDownload: {
        title: '下載已開始，接下來：',
        fallback: '沒有開始下載？[前往 GitHub Releases]',
        steps: [
          '打開下載的安裝檔，把 umuo 拖進「應用程式」資料夾。',
          '首次打開若被攔下，到「系統設定 › 隱私權與安全性」點「仍要打開」。',
          '依引導選擇模型供應商、填入你的 API 金鑰；劃詞翻譯需要授予輔助使用權限。',
        ],
      },
    },
  },
}
