import type { SiteContent } from './types'

/**
 * English copy. Structure follows zh-cn.ts; facts come from docs/PRD.md (v0.5: text,
 * screenshot and voice; 7-day trial, US$9 once, BYOK only). Wording is written for English readers, not translated.
 */
export const en: SiteContent = {
  seo: {
    title: 'umuo: Translate what you see, write, and say on Mac',
    description:
      'umuo translates in any app on your Mac: ⌥D for selected text, ⌥A to type and translate, ⇧⇧ to replace what you typed in place, ⌥S for screenshots. Use your own API key (GPT, Claude, Gemini, and more) or a local model. 7-day free trial, then US$9 once, no account. Hold Fn to speak and let go to type the translation.',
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
    titleCycle: { before: 'Translate what you ', words: ['see', 'write', 'say'] },
    pauseTitle: 'Pause title animation',
    subtitle:
      'Press a shortcut in any app and your text becomes its translation. Selections, screenshots and speech, too.',
    providers: 'Supported model providers',
    license: {
      opening: 'Opening checkout…',
      unavailable: 'Payment isn’t available right now. Please try again later.',
      error: 'Couldn’t open checkout. Please try again.',
      pending: 'Confirming your payment, usually a few seconds…',
      ready: 'Thank you! Here is your license key:',
      howTo:
        'Paste it in umuo under Settings → License. The key is shown only here, so keep it somewhere safe.',
      keyLabel: 'License key',
      copy: 'Copy',
      copied: 'Copied',
      failed:
        'Couldn’t fetch your key. Reload the page, or email your order number to hello@umuo.app.',
    },
    demo: {
      label: 'Translation preview',
      modes: [
        {
          id: 'write',
          name: 'Lightning Replace',
          keys: ['⇧', '⇧'],
          before: 'I won’t take the blame, but I’ll do the dishes.',
          beforeLang: 'en',
          after: '这锅我不背，但碗我可以洗。',
          afterLang: 'zh-Hans',
        },
        {
          id: 'read',
          name: 'Selection',
          keys: ['⌥', 'D'],
          before: '这场会不如换成一个三明治。',
          beforeLang: 'zh-Hans',
          after: 'This meeting could’ve been a sandwich.',
          afterLang: 'en',
        },
        {
          id: 'ocr',
          name: 'Screenshot',
          keys: ['⌥', 'S'],
          before: '午前0時を過ぎたら、プリンターに餌を与えないでください。',
          beforeLang: 'ja',
          after: 'DO NOT FEED THE PRINTER AFTER MIDNIGHT.',
          afterLang: 'en',
        },
        {
          id: 'speak',
          name: 'Voice',
          keys: ['Fn'],
          before: 'Um, so, coffee first. Then pretend I have a plan.',
          beforeLang: 'en',
          after: '先喝杯咖啡，再假装有计划。',
          afterLang: 'zh-Hans',
        },
      ],
    },
    platform: {
      offer: '7-day free trial, US$9 once. [Open source], your API key or local model',
      requirement: 'macOS 14+, Apple Silicon',
      actionLabel: 'Download for macOS',
      statusLabel: 'Preview',
      afterDownload: {
        title: 'Install and set up umuo',
        fallback: 'Download didn’t start? [Get umuo from GitHub Releases]',
        steps: [
          'Open the downloaded disk image and drag umuo to Applications.',
          'In setup, enter an API key for your provider or connect a local model.',
        ],
      },
    },
  },
  pages: {
    pricing: {
      title: 'Pricing',
      description:
        'umuo pricing: a 7-day free trial with every feature, then US$9 once with no renewal. Up to 3 Macs, updates for life, refundable for 14 days.',
      trial: {
        name: 'Trial',
        amount: 'US$0',
        cadence: '7 days, all features',
        items: [
          'Selection, input, screenshot and voice translation, plus Lightning Replace',
          'No sign-up, no card',
          'Your own API key, or a local model',
        ],
      },
      license: {
        name: 'umuo License',
        amount: 'US$9',
        cadence: 'One payment, no renewal',
        items: [
          'Up to 3 Macs; unlink one yourself to switch',
          'Updates for life',
          'Full refund within 14 days of purchase',
        ],
      },
      buy: 'Buy a license',
      note: 'Waffo handles payment and tax; you pay your model provider separately. Macs that had umuo installed before the first paid version can keep using it for free. The source is public, so you can also build it yourself.',
    },
    terms: {
      title: 'Terms of Service',
      description:
        'umuo Terms of Service: software license, free trial, buying and activating a license, refunds, data handling and contact details.',
      updated: 'Last updated: 2026-12-23',
      sections: [
        {
          heading: 'Who we are',
          body: 'umuo is provided by umuo.app, based in Japan (“we”). These terms cover the umuo macOS app, the umuo.app website and purchases of the umuo License. By using or buying, you agree to them.',
        },
        {
          heading: 'Software license',
          body: 'umuo’s source code is released under GPL-3.0. Your rights to use, modify and distribute the software are set by GPL-3.0, you can build it from source yourself, and nothing here limits those rights. A umuo License pays for the app we sign and have notarized by Apple, automatic updates and support.',
        },
        {
          heading: 'Free trial and existing users',
          body: 'You can try the app we publish free for 7 days, with every feature, no sign-up and no payment details. The trial starts when you first open the app. If no license is activated when it ends, text translation, screenshot translation and voice input stop working; settings, translation history and updates remain available. Macs that had umuo installed before the first paid version was released can keep using it for free, with no activation.',
        },
        {
          heading: 'Model providers',
          body: 'umuo does not supply AI models or credits. You connect your own API key or a local model, and your agreement with that provider governs its charges and data handling. AI translations can be wrong, so check them before relying on them.',
        },
        {
          heading: 'Buying and receiving a license',
          body: 'The umuo License costs US$9, paid once, with no automatic renewal, and includes all later updates. Any applicable tax is calculated at checkout. Waffo handles payment; we never see your full card number. Once payment is confirmed, your license key appears on the web page right away; paste it in umuo under Settings → License to activate. After the key is first shown, you can view it again on that page for 1 hour only. If you do not collect it within 7 days of payment, it can no longer be shown. We store only a hash of the key and cannot recover a lost one, so keep it safe.',
        },
        {
          heading: 'Activation and devices',
          body: 'One license can be active on up to 3 Macs at a time. To switch, unlink an old Mac yourself and activate the new one. Once activated, umuo verifies the license online every 24 hours; without a connection, you can keep using it for 14 days.',
        },
        {
          heading: 'Refunds',
          body: 'Within 14 days of purchase, email hello@umuo.app with your order number for a full refund. The money goes back to your original payment method. After a refund the license is no longer valid, and Macs activated with it return to the unactivated state. Your other statutory rights are not affected.',
        },
        {
          heading: 'Data',
          body: 'What you translate never passes through our servers. When you buy, Waffo handles your email, billing and payment details under its own privacy policy. We keep the order number, a randomly generated buyer ID, the license status, a hash of the key, and the ID, name and activation time of each activated device. The key itself is held for up to 7 days so you can collect it. When you activate, umuo sends the key, a random device ID and your computer’s name to umuo.app; later checks send the key and device ID. Our server also receives your IP address, used for short-term rate limiting, and our host, Cloudflare, keeps access logs. We do not sell personal information. See the Privacy Policy for details.',
        },
        {
          heading: 'Disclaimer and liability',
          body: 'The software and website are provided “as is”, without warranties of any kind, express or implied. For damage caused by our ordinary negligence, our total liability is limited to the amount you paid for the umuo License. This limit does not apply to intent or gross negligence, or to any liability the law does not allow us to limit.',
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
          body: 'What you translate, your settings and your translation history stay on your Mac and are not sent to us. Text in screenshots is recognized on your Mac. Voice recordings are transcribed on your Mac and deleted right afterwards. Translation history is kept for 90 days by default; you can delete it, change how long it is kept or turn it off in umuo. Text to be translated goes directly from your Mac to the model provider you chose, under that provider’s privacy policy. With a model running on your Mac, the text never leaves it. API keys are stored in the system Keychain and sent only to the matching provider when you make a request. Your license key, a random device ID, the trial start time and the activation record are also stored only in the Keychain. The app contains no analytics or telemetry.',
        },
        {
          heading: 'Other connections the app makes',
          body: 'Checking for and downloading updates connects to GitHub, and the first use of voice input downloads a model from Hugging Face. These services receive your IP address. When you activate a license, the app sends our server the license key, a randomly generated device ID and your computer’s name, which is used to tell your devices apart in the device list. After that it verifies the license every 24 hours, sending the key and device ID; without a connection, you can keep using it for 14 days. Unlinking a device also sends the key and that device’s ID. If you have never entered a key, the app makes no license-related connections.',
        },
        {
          heading: 'The website',
          body: 'The website uses no advertising or analytics tracking. If you switch the language, we set a cookie named umuo-lang that lasts one year. If you switch the theme, your choice is saved in your browser. After a purchase, a pickup code is kept temporarily in the current tab. When you visit, the server receives your IP address, browser information and the address you requested. IP addresses are used for short-term rate limiting. Access logs are kept with our host, Cloudflare, for up to 7 days.',
        },
        {
          heading: 'Purchases and licenses',
          body: 'Waffo handles payment and collects your email, billing and payment details under its own privacy policy. We can see order and buyer details in our Waffo dashboard to handle refunds and questions, but never your full card number. Our server keeps the order number, a randomly generated buyer ID, the license status, the time it was last updated and a hash of the key, plus the device ID, name and activation time of each activated Mac, so it can verify licenses and enforce the device limit. The key itself is held for up to 7 days, only so you can collect it.',
        },
        {
          heading: 'Sharing, legal basis and retention',
          body: 'We do not sell personal information. Apart from Cloudflare and Waffo for the purposes above, we disclose data only when the law requires it. These providers may process data outside your country or region. We process purchase data to perform our contract with you, and log and rate-limiting data based on our legitimate interest in keeping the website secure. License and device records are kept indefinitely so you can activate again later; unlinking a device deletes its record. Emails you send us are used only to handle your request.',
        },
        {
          heading: 'Your rights, changes and contact',
          body: 'You can ask to see, correct or delete the personal information we hold, and you can object to or restrict our processing. Email hello@umuo.app, with your order number if it concerns a purchase. Once a license record is deleted, its key stops working. You can also complain to your local data protection authority. If this policy changes, we update this page and the date above.',
        },
      ],
    },
  },
}
