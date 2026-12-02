import type { SiteContent } from './types'

/**
 * English copy. Structure follows zh-cn.ts; facts come from docs/PRD.md (v0.5: text,
 * screenshot and voice; free, BYOK only). Wording is written for English readers, not translated.
 */
export const en: SiteContent = {
  seo: {
    title: 'umuo: Translate what you see, write, and say on Mac',
    description:
      'umuo translates in any app on your Mac: ⌃⌃ for selected text, ⌃⌃ with nothing selected to type and translate, ⌥⌥ to replace what you typed in place, ⌥⌘O for screenshots. Use your own API key (GPT, Claude, Gemini, and more) or a local model—free, with no subscription or account. Voice input included.',
    ogLocale: 'en_US',
  },
  nav: {
    languageLabel: 'Language',
    skipToContent: 'Skip to main content',
    themeLabel: 'Theme',
    themeToLight: 'Switch to light theme',
    themeToDark: 'Switch to dark theme',
  },
  hero: {
    shortcutBadge: 'Shortcut-driven',
    title: {
      before: 'Translate what you ',
      words: ['see', 'write', 'say'],
      label: 'Translate what you see, write, and say',
    },
    subtitle:
      'Translate selected text or screenshots, replace text in place, or speak to enter a translation.',
    providers: 'Supported model providers',
    pauseMotion: 'Pause homepage animations',
    resumeMotion: 'Resume homepage animations',
    demo: {
      label: 'Translation preview',
      modes: [
        {
          id: 'write',
          hint: 'Tap ⌥ twice to watch it swap in place again',
          name: 'Lightning Replace',
          keys: ['⌥', '⌥'],
          before: 'I won’t take the blame, but I’ll do the dishes.',
          beforeLang: 'en',
          after: '这锅我不背，但碗我可以洗。',
          afterLang: 'zh-Hans',
          note: 'Only swaps if you’re still in the same box. Switch away or cancel, and your text stays put.',
        },
        {
          id: 'read',
          hint: 'Tap ⌃ twice to replay the popup',
          name: 'Selection',
          keys: ['⌃', '⌃'],
          before: '这场会不如换成一个三明治。',
          beforeLang: 'zh-Hans',
          after: 'This meeting could’ve been a sandwich.',
          afterLang: 'en',
        },
        {
          id: 'ocr',
          hint: 'Screenshots happen on your Mac—press ⌥⌘O and drag over anything',
          name: 'Screenshot',
          keys: ['⌥', '⌘', 'O'],
          before: '午前0時を過ぎたら、プリンターに餌を与えないでください。',
          beforeLang: 'ja',
          after: 'DO NOT FEED THE PRINTER AFTER MIDNIGHT.',
          afterLang: 'en',
        },
        {
          id: 'speak',
          hint: 'Hold right ⌘ and speak, let go to translate; hold Fn to clean up rambling in the same language',
          name: 'Voice',
          keys: ['Right ⌘'],
          before: 'Um, so, coffee first. Then pretend I have a plan.',
          beforeLang: 'en',
          after: '先喝杯咖啡，再假装有计划。',
          afterLang: 'zh-Hans',
          note: 'Transcribed right on your Mac, nothing uploaded. First run grabs a ~560 MB voice model.',
        },
      ],
    },
    platform: {
      offer: 'Free and [open source]. Your own API key or a local model, no account.',
      requirement: 'macOS 14+, Apple Silicon (M-series) only',
      actionLabel: 'Download for macOS',
      statusLabel: 'Preview',
      note: 'Not notarized yet. If macOS blocks it, open Privacy & Security and click “Open Anyway”.',
      afterDownload: {
        title: 'Your download has started. Next:',
        fallback: 'Didn’t start? [Get it from GitHub Releases]',
        steps: [
          'Open the downloaded installer and drag umuo into your Applications folder.',
          'If macOS blocks it on first launch, open System Settings › Privacy & Security and click “Open Anyway”.',
          'Follow the setup to pick a model provider and enter your API key. Selection translation needs Accessibility permission.',
        ],
      },
    },
  },
}
