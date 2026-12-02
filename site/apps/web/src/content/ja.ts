import type { SiteContent } from './types'

/**
 * 日本語コピー。事実はルートの docs/PRD.md（v0.5：文字 / スクリーンショット / 音声の 3 本柱、無料・BYOK のみ）に基づく。
 * 中国語版の直訳ではなく、日本語のプロダクトサイトとして書いた文章。
 */
export const ja: SiteContent = {
  seo: {
    title: 'umuo — 読む・書く・話すを翻訳 | Mac AI 翻訳',
    description:
      'umuo は macOS 向けの AI 翻訳アプリ。⌃⌃ で選択範囲を翻訳、何も選択していなければ ⌃⌃ で入力翻訳、⌥⌥ で入力欄をその場で置き換え、⌥⌘O でスクリーンショット翻訳。自分の API キー（GPT、Claude、Gemini など）やローカルモデルでそのまま使え、完全無料でサブスクリプションもアカウントも不要です。音声入力にも対応しています。',
    ogLocale: 'ja_JP',
  },
  nav: {
    languageLabel: '言語',
    skipToContent: 'メインコンテンツへ移動',
    themeLabel: 'テーマ',
    themeToLight: 'ライトテーマに切り替え',
    themeToDark: 'ダークテーマに切り替え',
  },
  hero: {
    shortcutBadge: 'ショートカットで操作',
    title: {
      words: ['見るもの', '書くもの', '話すこと'],
      after: 'を翻訳',
      label: '見るものも、書くものも、話すことも翻訳',
    },
    subtitle:
      '選択した文字やスクリーンショットを翻訳。入力した文はその場で置き換え、話した言葉は訳文として入力できます。',
    providers: '対応モデルプロバイダー',
    pauseMotion: 'ホームのアニメーションを一時停止',
    resumeMotion: 'ホームのアニメーションを再開',
    demo: {
      label: '翻訳プレビュー',
      modes: [
        {
          id: 'write',
          hint: '⌥ を 2 回押すと、その場で入れ替わる様子をもう一回見られます',
          name: '瞬間置換',
          keys: ['⌥', '⌥'],
          before: '責任は取れないけど、皿洗いなら任せて。',
          beforeLang: 'ja',
          after: 'I won’t take the blame, but I’ll do the dishes.',
          afterLang: 'en',
          note: '同じ入力欄にいるときだけ置き換えます。途中で切り替えたりキャンセルしたら原文のまま。',
        },
        {
          id: 'read',
          hint: '⌃ を 2 回押すと、選択翻訳をもう一回再生します',
          name: '選択翻訳',
          keys: ['⌃', '⌃'],
          before: 'This meeting could’ve been a sandwich.',
          beforeLang: 'en',
          after: 'この会議、サンドイッチでも食べてた方がマシだった。',
          afterLang: 'ja',
        },
        {
          id: 'ocr',
          hint: 'スクショは Mac 上で ⌥⌘O を押して囲むと試せます',
          name: 'スクショ翻訳',
          keys: ['⌥', '⌘', 'O'],
          before: 'DO NOT FEED THE PRINTER AFTER MIDNIGHT.',
          beforeLang: 'en',
          after: '午前0時を過ぎたら、プリンターに餌を与えないでください。',
          afterLang: 'ja',
        },
        {
          id: 'speak',
          hint: '右 ⌘ をタップして話し、もう一度タップで訳文に。同じ言語のまま整えたいときは Fn を押しながら話す',
          name: '音声入力',
          keys: ['右⌘'],
          before: 'えーと、まずコーヒー。それから計画があるふりをしよう。',
          beforeLang: 'ja',
          after: 'Coffee first. Pretend to have a plan later.',
          afterLang: 'en',
          note: '文字起こしはこの Mac の中だけで完結。初回だけ約 560 MB の音声モデルをダウンロードします。',
        },
      ],
    },
    platform: {
      offer:
        '無料の[オープンソース]。ご自身の API キーかローカルモデルで使え、アカウントは不要です。',
      requirement: 'macOS 14 以降、Apple Silicon（M シリーズ）専用',
      actionLabel: 'macOS 版をダウンロード',
      statusLabel: 'プレビュー版',
      note: '未公証です。開けない場合は「プライバシーとセキュリティ」で「このまま開く」を押してください。',
      afterDownload: {
        title: 'ダウンロードを開始しました。次の手順：',
        fallback: '始まらない場合は [GitHub Releases から入手]',
        steps: [
          'ダウンロードしたインストーラを開き、umuo を「アプリケーション」フォルダへドラッグします。',
          '初回起動がブロックされたら「システム設定 › プライバシーとセキュリティ」で「このまま開く」を押します。',
          '案内に沿ってモデルプロバイダーを選び、API キーを入力します。選択翻訳にはアクセシビリティの許可が必要です。',
        ],
      },
    },
  },
}
