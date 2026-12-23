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
    title: 'Translate what you see, write, and say',
    subtitle:
      'Replace what you type with its translation in the same field, or speak to insert a translation. Translate selected text and screenshots, too.',
    providers: 'Supported model providers',
    support: {
      offer:
        'Every feature is free and unlocked. If you like umuo, you can [chip in] (US$9, once) and get a Supporter badge in Settings.',
      opening: 'Opening checkout…',
      unavailable: 'Checkout isn’t open yet. Please come back later.',
      error: 'Couldn’t open checkout. Please try again.',
      pending: 'Confirming your payment, usually a few seconds…',
      ready: 'Thank you! Here is your supporter key:',
      howTo:
        'Paste it in umuo under Settings → About → Support umuo. The key is shown only here, so keep it somewhere safe.',
      keyLabel: 'Supporter key',
      copy: 'Copy',
      copied: 'Copied',
      failed: 'Couldn’t fetch your key. Reload the page, or check your payment confirmation email.',
    },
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
        'Free and [open source], no account. Use your own API key or a local model—requests go straight to your provider, key stays in Keychain.',
      requirement: 'macOS 14+, Apple Silicon (M-series) only, Apple-notarized',
      actionLabel: 'Download for macOS',
      statusLabel: 'Preview',
      copyLinkLabel: 'Copy link for Mac',
      copyLinkCopied: 'Link copied',
      afterDownload: {
        title: 'Install and set up umuo',
        fallback: 'Download didn’t start? [Get umuo from GitHub Releases]',
        steps: [
          'Open the downloaded disk image and drag umuo to Applications.',
          'In setup, enter an API key for your provider or connect a local model. Allow Accessibility access to translate selected text.',
        ],
      },
    },
  },
  pages: {
    pricing: {
      title: 'Pricing',
      description:
        'umuo pricing: every feature is free. An optional Supporter License costs US$9 once, with no renewal, paid through Waffo and refundable for 14 days.',
      lead: 'Every umuo feature is free. If you want to back its development, buy a Supporter License: pay once, no renewal.',
      free: {
        name: 'umuo',
        amount: 'US$0',
        cadence: 'Free, all features',
        items: [
          'Selection, input, screenshot and voice translation, plus Flash Replace',
          'Your own API key, or a local model',
          'Future updates',
          'You pay your model provider directly for usage',
        ],
      },
      supporter: {
        name: 'Supporter License',
        amount: 'US$9',
        cadence: 'One payment, no renewal',
        items: [
          'A license key, shown on the web page right after payment',
          'A Supporter thank-you in umuo’s Settings once activated',
          'Backs umuo’s continued development',
          'Unlocks no extra features: they are all free already',
        ],
      },
      buy: 'Buy a Supporter License',
      note: 'Payment is handled by Waffo. Tax is calculated at checkout for your region. Full refund within 14 days of purchase.',
    },
    terms: {
      title: 'Terms of Service',
      description:
        'umuo Terms of Service: software license, buying and receiving a Supporter License, refunds, data handling and contact details.',
      updated: 'Last updated: 2026-12-22',
      sections: [
        {
          heading: 'Who we are',
          body: 'umuo is provided by umuo.app, based in Japan (“we”). These terms cover the umuo macOS app, the umuo.app website and purchases of the Supporter License. By using or buying, you agree to them.',
        },
        {
          heading: 'Software license',
          body: 'umuo is free of charge and its source code is released under GPL-3.0. Your rights to use, modify and distribute the software are set by GPL-3.0, and nothing here limits them.',
        },
        {
          heading: 'Model providers',
          body: 'umuo does not supply AI models or credits. You connect your own API key or a local model, and your agreement with that provider governs its charges and data handling. AI translations can be wrong, so check them before relying on them.',
        },
        {
          heading: 'Buying and receiving a Supporter License',
          body: 'The Supporter License is an optional purchase of US$9, paid once, with no automatic renewal. Any applicable tax is calculated at checkout. Waffo handles payment; we never see your full card number. Once payment is confirmed, your license key appears on the web page right away; paste it into umuo’s Settings to activate it. The license shows a supporter badge and unlocks no extra features. After the key is first shown, you can view it again on that page for 1 hour only. If you do not collect it within 7 days of payment, it can no longer be shown. We store only a hash of the key and cannot recover a lost one, so keep it safe.',
        },
        {
          heading: 'Refunds',
          body: 'Within 14 days of purchase, email hello@umuo.app with your order number for a full refund. The money goes back to your original payment method, and the key can no longer be used for new activations. Your other statutory rights are not affected.',
        },
        {
          heading: 'Data',
          body: 'What you translate never passes through our servers. When you buy, Waffo handles your email, billing and payment details under its own privacy policy. We keep the order number, a randomly generated buyer ID, the license status and a hash of the key. The key itself is held for up to 7 days so you can collect it. When you activate, umuo sends the key to umuo.app to verify it, and our server also receives your IP address. IP addresses are used for short-term rate limiting, and our host, Cloudflare, also keeps access logs. We do not sell personal information.',
        },
        {
          heading: 'Disclaimer and liability',
          body: 'The software and website are provided “as is”, without warranties of any kind, express or implied. For damage caused by our ordinary negligence, our total liability is limited to the amount you paid for the Supporter License. This limit does not apply to intent or gross negligence, or to any liability the law does not allow us to limit.',
        },
        {
          heading: 'Governing law, changes and contact',
          body: 'These terms are governed by the laws of Japan; mandatory consumer protections where you live still apply. If the terms change, we update this page and the date above. Completed purchases stay under the terms in force when you bought. Questions? Email hello@umuo.app.',
        },
      ],
    },
    privacy: {
      title: 'Privacy Policy',
      description:
        'umuo Privacy Policy: what data the app and website handle, who receives it, how long it is kept, and how to see or delete it.',
      updated: 'Last updated: 2026-12-23',
      sections: [
        {
          heading: 'Scope',
          body: 'This policy explains how the umuo macOS app and the umuo.app website handle personal information. umuo is provided by umuo.app, based in Japan (“we”). You do not need an account to use it.',
        },
        {
          heading: 'The umuo app',
          body: 'What you translate, your settings and your translation history stay on your Mac and are not sent to us. Text in screenshots is recognized on your Mac. Voice recordings are transcribed on your Mac and deleted right afterwards. Translation history is kept for 90 days by default; you can delete it, change how long it is kept or turn it off in umuo. Text to be translated goes directly from your Mac to the model provider you chose, under that provider’s privacy policy. With a model running on your Mac, the text never leaves it. API keys are stored in the system Keychain and sent only to the matching provider when you make a request. The app contains no analytics or telemetry.',
        },
        {
          heading: 'Other connections the app makes',
          body: 'Checking for and downloading updates connects to GitHub, and the first use of voice input downloads a model from Hugging Face. These services receive your IP address. The app connects to our server only when you activate a Supporter License, and sends the license key.',
        },
        {
          heading: 'The website',
          body: 'The website uses no advertising or analytics tracking. If you switch the language, we set a cookie named umuo-lang that lasts one year. If you switch the theme, your choice is saved in your browser. After a purchase, a pickup code is kept temporarily in the current tab. When you visit, the server receives your IP address, browser information and the address you requested. IP addresses are used for short-term rate limiting. Access logs are kept with our host, Cloudflare, for up to 7 days.',
        },
        {
          heading: 'Purchases and the Supporter License',
          body: 'Waffo handles payment and collects your email, billing and payment details under its own privacy policy. We can see order and buyer details in our Waffo dashboard to handle refunds and questions, but never your full card number. Our server keeps the order number, a randomly generated buyer ID, the license status, the time it was last updated and a hash of the key, so it can verify activations. The key itself is held for up to 7 days, only so you can collect it.',
        },
        {
          heading: 'Sharing, legal basis and retention',
          body: 'We do not sell personal information. Apart from Cloudflare and Waffo for the purposes above, we disclose data only when the law requires it. These providers may process data outside your country or region. We process purchase data to perform our contract with you, and log and rate-limiting data based on our legitimate interest in keeping the website secure. License records are kept indefinitely so you can activate again later. Emails you send us are used only to handle your request.',
        },
        {
          heading: 'Your rights, changes and contact',
          body: 'You can ask to see, correct or delete the personal information we hold, and you can object to or restrict our processing. Email hello@umuo.app, with your order number if it concerns a purchase. Once a license record is deleted, its key can no longer be activated. You can also complain to your local data protection authority. If this policy changes, we update this page and the date above.',
        },
      ],
    },
  },
}
