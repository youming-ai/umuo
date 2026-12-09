import type { SiteContent } from './types'

/**
 * English copy. Structure follows zh-cn.ts; facts come from docs/PRD.md (v0.5: text,
 * screenshot and voice; free, BYOK only). Wording is written for English readers, not translated.
 */
export const en: SiteContent = {
  seo: {
    title: 'umuo: Translate what you see, write, and say on Mac',
    description:
      'umuo translates in any app on your Mac: ⌥D for selected text, ⌥A to type and translate, ⇧⇧ to replace what you typed in place, ⌥S for screenshots. Use your own API key (GPT, Claude, Gemini, and more) or a local model—free, with no subscription or account. Hold Fn to speak and let go to type the translation.',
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
      'Replace what you type with its translation in the same field, or speak to insert a translation. Translate selected text and screenshots, too.',
    providers: 'Supported model providers',
    pauseMotion: 'Pause homepage animations',
    resumeMotion: 'Resume homepage animations',
    demo: {
      label: 'Translation preview',
      modes: [
        {
          id: 'write',
          hint: 'Press ⇧ twice to replay in-place translation.',
          name: 'Lightning Replace',
          keys: ['⇧', '⇧'],
          before: 'I won’t take the blame, but I’ll do the dishes.',
          beforeLang: 'en',
          after: '这锅我不背，但碗我可以洗。',
          afterLang: 'zh-Hans',
          note: 'The translation replaces your text in the same field. If you switch fields or cancel, your original text stays put.',
        },
        {
          id: 'read',
          hint: 'Press ⌥D to replay selected-text translation.',
          name: 'Selection',
          keys: ['⌥', 'D'],
          before: '这场会不如换成一个三明治。',
          beforeLang: 'zh-Hans',
          after: 'This meeting could’ve been a sandwich.',
          afterLang: 'en',
        },
        {
          id: 'ocr',
          hint: 'On your Mac, press ⌥S and drag to select an area.',
          name: 'Screenshot',
          keys: ['⌥', 'S'],
          before: '午前0時を過ぎたら、プリンターに餌を与えないでください。',
          beforeLang: 'ja',
          after: 'DO NOT FEED THE PRINTER AFTER MIDNIGHT.',
          afterLang: 'en',
        },
        {
          id: 'speak',
          hint: 'Hold Fn while you speak. Release it to insert the translation.',
          name: 'Voice',
          keys: ['Fn'],
          before: 'Um, so, coffee first. Then pretend I have a plan.',
          beforeLang: 'en',
          after: '先喝杯咖啡，再假装有计划。',
          afterLang: 'zh-Hans',
          note: 'Speech is transcribed on your Mac. The first use downloads a speech model.',
        },
      ],
    },
    platform: {
      offer:
        'Free and [open source]. Bring your own API key or use a local model. No account needed.',
      requirement: 'macOS 14+, Apple Silicon (M-series) only',
      actionLabel: 'Download for macOS',
      statusLabel: 'Preview',
      note: 'Not notarized yet. If macOS blocks it, open Privacy & Security and click “Open Anyway”.',
      afterDownload: {
        title: 'Install and set up umuo',
        fallback: 'Download didn’t start? [Get umuo from GitHub Releases]',
        steps: [
          'Open the downloaded disk image and drag umuo to Applications.',
          'If macOS blocks it on first launch, open System Settings › Privacy & Security and click “Open Anyway”.',
          'In setup, enter an API key for your provider or connect a local model. Allow Accessibility access to translate selected text.',
        ],
      },
    },
  },
}
