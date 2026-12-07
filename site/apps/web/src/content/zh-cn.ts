import type { SiteContent } from './types'

/**
 * 简体中文文案（首发语言，也是其他语言的参考文本）。
 * 事实性内容来自根目录 docs/PRD.md（v0.5：文字 / 截图 / 语音三项核心，免费、纯 BYOK）。
 */
export const zhCn: SiteContent = {
  seo: {
    title: 'umuo — 所见皆可译 | macOS AI 翻译',
    description:
      'umuo 是 macOS 上的 AI 翻译工具：⌥D 划词翻译、⌥A 输入翻译、⇧⇧ 闪电替换、⌥S 截图翻译。接上自己的 Key（GPT、Claude、Gemini 等）或本地模型即可使用，完全免费，无订阅、无需账号。按住 Fn 说话，松开即译成目标语言写入。',
    ogLocale: 'zh_CN',
  },
  nav: {
    languageLabel: '语言',
    skipToContent: '跳到主要内容',
    themeLabel: '主题',
    themeToLight: '切换到浅色主题',
    themeToDark: '切换到深色主题',
  },
  hero: {
    shortcutBadge: '快捷键驱动',
    title: {
      before: '所',
      words: ['见', '写', '说'],
      after: '皆可译',
      label: '看见的、写下的、说出口的，都能译',
    },
    subtitle: '划词、截图都能译。输入框里的文字可以原地换成译文，也可以开口说话，让译文直接填入。',
    providers: '支持的模型供应商',
    pauseMotion: '暂停首页动画',
    resumeMotion: '继续首页动画',
    demo: {
      label: '翻译预览',
      modes: [
        {
          id: 'write',
          hint: '连按两下 ⇧，重播替换演示。',
          name: '闪电替换',
          keys: ['⇧', '⇧'],
          before: '这锅我不背，但碗我可以洗。',
          beforeLang: 'zh-Hans',
          after: 'I won’t take the blame, but I’ll do the dishes.',
          afterLang: 'en',
          note: '还在原来的输入框里才替你换；中途切走或取消，原文原封不动。',
        },
        {
          id: 'read',
          hint: '按 ⌥D，重播划词演示。',
          name: '划词翻译',
          keys: ['⌥', 'D'],
          before: 'This meeting could’ve been a sandwich.',
          beforeLang: 'en',
          after: '这会开得还不如去吃个三明治。',
          afterLang: 'zh-Hans',
        },
        {
          id: 'ocr',
          hint: '在 Mac 上按 ⌥S，拖动框选要翻译的区域。',
          name: '截图翻译',
          keys: ['⌥', 'S'],
          before: 'DO NOT FEED THE PRINTER AFTER MIDNIGHT.',
          beforeLang: 'en',
          after: '午夜过后，请勿喂食打印机。',
          afterLang: 'zh-Hans',
        },
        {
          id: 'speak',
          hint: '按住 Fn 说话，松开后自动填入译文。',
          name: '语音输入',
          keys: ['Fn'],
          before: '嗯，那个，先喝杯咖啡，再假装有计划。',
          beforeLang: 'zh-Hans',
          after: 'Coffee first. Pretend to have a plan later.',
          afterLang: 'en',
          note: '语音在 Mac 上转写。首次使用需下载约 590 MB 的语音模型。',
        },
      ],
    },
    platform: {
      offer: '免费[开源]，接你自己的 API Key 或本地模型，无需账号。',
      requirement: 'macOS 14+，仅支持 Apple Silicon（M 系列芯片）',
      actionLabel: '下载 macOS 版',
      statusLabel: '预览版',
      note: '预览版未经 Apple 公证，首次打开如被拦截，到「隐私与安全性」点「仍要打开」。',
      afterDownload: {
        title: '下载已开始，接下来：',
        fallback: '没有开始下载？[前往 GitHub Releases]',
        steps: [
          '打开下载的磁盘映像，把 umuo 拖进「应用程序」文件夹。',
          '首次打开如被拦截，到「系统设置 › 隐私与安全性」点「仍要打开」。',
          '按引导填写模型供应商的 API Key，或连接本地模型。使用划词翻译需授予辅助功能权限。',
        ],
      },
    },
  },
}
