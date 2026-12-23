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
    title: '看见的、写下的、\n说出口的，都能译',
    titleCycle: { before: '所', words: ['见', '写', '说'], after: '皆可译' },
    pauseTitle: '暂停标题动画',
    subtitle: '在任意 App 里按下快捷键，原文就地换成译文。划词、截图、语音也能译。',
    providers: '支持的模型供应商',
    pauseProviders: '暂停供应商滚动',
    support: {
      opening: '正在打开收银台…',
      unavailable: '支付暂未开放，稍后再来。',
      error: '收银台没打开，请稍后再试。',
      pending: '正在确认付款，通常几秒钟…',
      ready: '谢谢支持！这是你的支持者密钥：',
      howTo:
        '在 umuo 的「设置 → 关于 → 支持 umuo」粘贴即可激活。密钥只在这里显示一次，请妥善保存。',
      keyLabel: '支持者密钥',
      copy: '复制',
      copied: '已复制',
      failed: '没能取到密钥：刷新页面重试，或查看付款确认邮件。',
    },
    demo: {
      label: '翻译预览',
      modes: [
        {
          id: 'write',
          name: '闪电替换',
          keys: ['⇧', '⇧'],
          before: '这锅我不背，但碗我可以洗。',
          beforeLang: 'zh-Hans',
          after: 'I won’t take the blame, but I’ll do the dishes.',
          afterLang: 'en',
        },
        {
          id: 'read',
          name: '划词翻译',
          keys: ['⌥', 'D'],
          before: 'This meeting could’ve been a sandwich.',
          beforeLang: 'en',
          after: '这会开得还不如去吃个三明治。',
          afterLang: 'zh-Hans',
        },
        {
          id: 'ocr',
          name: '截图翻译',
          keys: ['⌥', 'S'],
          before: 'DO NOT FEED THE PRINTER AFTER MIDNIGHT.',
          beforeLang: 'en',
          after: '午夜过后，请勿喂食打印机。',
          afterLang: 'zh-Hans',
        },
        {
          id: 'speak',
          name: '语音输入',
          keys: ['Fn'],
          before: '嗯，那个，先喝杯咖啡，再假装有计划。',
          beforeLang: 'zh-Hans',
          after: 'Coffee first. Pretend to have a plan later.',
          afterLang: 'en',
        },
      ],
    },
    platform: {
      offer: '免费、[开源]，用自己的 API Key 或本地模型',
      requirement: 'macOS 14+，Apple Silicon',
      actionLabel: '下载 macOS 版',
      statusLabel: '预览版',
      copyLinkLabel: '复制链接，在 Mac 上打开',
      copyLinkCopied: '已复制链接',
      afterDownload: {
        title: '接下来：安装并设置 umuo',
        fallback: '下载没开始？[前往 GitHub Releases]',
        steps: [
          '打开下载的磁盘映像，把 umuo 拖进「应用程序」文件夹。',
          '按引导填写模型供应商的 API Key，或连接本地模型。',
        ],
      },
    },
  },
  pages: {
    pricing: {
      title: '定价',
      description:
        'umuo 定价：全部功能免费；可选的支持者许可 US$9，一次付清、不续费，由 Waffo 处理付款，14 天内可退款。',
      free: {
        name: 'umuo',
        amount: 'US$0',
        cadence: '免费，全部功能',
        items: [
          '划词、输入、截图与语音翻译，闪电替换',
          '自带 API Key，或使用本地模型',
          '模型调用费用由你直接付给供应商',
        ],
      },
      supporter: {
        name: '支持者许可',
        amount: 'US$9',
        cadence: '一次付清，不续费',
        items: [
          '一枚许可证密钥，付款后立即在网页上领取',
          '激活后，umuo 设置里显示「支持者」致谢',
          '不额外解锁功能：功能本来就全部免费',
        ],
      },
      buy: '购买支持者许可',
      note: '付款由 Waffo 处理，税费在结账时按所在地区计算。购买 14 天内可全额退款。',
    },
    terms: {
      title: '服务条款',
      description: 'umuo 服务条款：软件许可、支持者许可的购买与交付、退款、数据处理与联系方式。',
      updated: '最后更新：2026-12-22',
      sections: [
        {
          heading: '关于我们',
          body: 'umuo 由 umuo.app（位于日本，以下称「我们」）提供。本条款适用于 umuo macOS 应用、umuo.app 网站与支持者许可的购买。使用或购买即表示你同意本条款。',
        },
        {
          heading: '软件许可',
          body: 'umuo 免费提供，源代码按 GPL-3.0 许可证发布。你对软件的使用、修改与分发权利以 GPL-3.0 为准，本条款不限制这些权利。',
        },
        {
          heading: '模型供应商',
          body: 'umuo 不提供 AI 模型或额度。你需要配置自己的 API Key 或本地模型，由此产生的费用与数据处理适用你与该供应商之间的约定。AI 译文可能有误，请在依赖之前自行核对。',
        },
        {
          heading: '支持者许可的购买与交付',
          body: '支持者许可为可选购买，价格 US$9，一次付清，不自动续费；适用税费在结账时计算。付款由 Waffo 处理，我们不接触你的完整卡号。付款确认后，许可证密钥会立即显示在网页上，粘贴到 umuo 的设置里即可激活。许可用于显示支持者标识，不解锁额外功能。密钥首次显示后，领取页面只在 1 小时内可以再次查看；付款后 7 天内没有领取，就无法再显示。我们只保存密钥的哈希，无法找回遗失的密钥，请妥善保存。',
        },
        {
          heading: '退款',
          body: '购买之日起 14 天内，可以发邮件到 hello@umuo.app 申请全额退款，请附上订单号。款项按原支付方式退回，退款后密钥不能再用于新的激活。法律赋予你的其他权利不受影响。',
        },
        {
          heading: '数据',
          body: '你翻译的内容不经过我们的服务器。购买时，邮箱、账单与支付信息由 Waffo 按其隐私政策处理；我们保存订单号、随机生成的买家标识、许可状态与密钥的哈希。密钥原文为了供你领取，最多暂存 7 天。激活时，umuo 会把密钥发送到 umuo.app 验证，服务器也会收到你的 IP 地址。IP 地址用于短时限流，网站托管商 Cloudflare 也会产生访问日志。我们不出售个人信息。',
        },
        {
          heading: '免责与责任限制',
          body: '软件与网站按「现状」提供，不作任何明示或默示的保证。因我们的一般过失造成的损害，我们的总责任以你为支持者许可支付的金额为限。这一上限不适用于故意或重大过失，也不适用于法律不允许限制的责任。',
        },
        {
          heading: '适用法律、变更与联系',
          body: '本条款适用日本法律，你所在地的强制性消费者保护规定仍然有效。条款如有变更，会更新本页与上方日期；已完成的购买适用购买时的条款。如有问题，请发邮件到 hello@umuo.app。',
        },
      ],
    },
    privacy: {
      title: '隐私政策',
      description: 'umuo 隐私政策：应用与网站处理哪些数据、发给谁、保存多久，以及如何查看或删除。',
      updated: '最后更新：2026-12-23',
      sections: [
        {
          heading: '适用范围',
          body: '本政策说明 umuo macOS 应用与 umuo.app 网站如何处理个人信息。umuo 由 umuo.app（位于日本，以下称「我们」）提供，使用时不需要账号。',
        },
        {
          heading: 'umuo 应用',
          body: '翻译内容、设置和翻译历史都保存在你的 Mac 上，不会发给我们。截图在本机识别文字；语音录音在本机转写，转写后立即删除。翻译历史默认保留 90 天，可以在 umuo 里删除、修改保留天数或关闭。需要翻译的文字会从你的 Mac 直接发给你选择的模型供应商，并适用该供应商的隐私政策；使用本机上的模型时，文字不会离开你的 Mac。API Key 存在系统钥匙串里，只在调用时发给对应的供应商。应用不含分析或遥测。',
        },
        {
          heading: '应用的其他联网',
          body: '检查和下载更新会连接 GitHub，首次使用语音时会从 Hugging Face 下载模型，这些服务会收到你的 IP 地址。只有在你激活支持者许可时，应用才会连接我们的服务器，并发送许可证密钥。',
        },
        {
          heading: '网站',
          body: '网站不使用广告或分析追踪。手动切换语言时，会写入一个名为 umuo-lang 的 Cookie，保留一年；切换主题时，选择保存在你的浏览器里；购买后，领取码临时保存在当前标签页。访问网站时，服务器会收到你的 IP 地址、浏览器信息和访问的地址。IP 地址用于短时限流；访问日志保存在网站托管商 Cloudflare，最多 7 天。',
        },
        {
          heading: '购买与支持者许可',
          body: '付款由 Waffo 处理，邮箱、账单与支付信息由 Waffo 按其隐私政策收集。我们可以在 Waffo 后台查看订单与买家信息，用于处理退款和咨询，但看不到完整卡号。我们的服务器保存订单号、随机生成的买家标识、许可状态、更新时间与密钥的哈希，用于验证激活。密钥原文只为供你领取而暂存，最多 7 天。',
        },
        {
          heading: '共享、依据与保存期限',
          body: '我们不出售个人信息。除上述用途中的 Cloudflare 与 Waffo 之外，我们只在法律要求时提供数据。这些服务商可能在你所在的国家或地区以外处理数据。我们处理购买数据是为了履行与你的合同，处理日志与限流数据是基于保障网站安全的正当利益。许可记录会一直保存，以便你以后重新激活；你发来的邮件只用于处理你的请求。',
        },
        {
          heading: '你的权利、变更与联系',
          body: '你可以要求查看、更正或删除我们持有的个人信息，也可以反对或限制我们处理。请发邮件到 hello@umuo.app，涉及购买时请附上订单号。删除许可记录后，该密钥不能再用于激活。你也可以向所在地的数据保护机构投诉。政策如有变更，会更新本页与上方日期。',
        },
      ],
    },
  },
}
