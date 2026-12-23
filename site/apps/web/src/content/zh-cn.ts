import type { SiteContent } from './types'

/**
 * 简体中文文案（首发语言，也是其他语言的参考文本）。
 * 事实性内容来自根目录 docs/PRD.md（v0.5：文字 / 截图 / 语音三项核心，7 天试用、US$9 买断、纯 BYOK）。
 */
export const zhCn: SiteContent = {
  seo: {
    title: 'umuo — 所见皆可译 | macOS AI 翻译',
    description:
      'umuo 是 macOS 上的 AI 翻译工具：⌥D 划词翻译、⌥A 输入翻译、⇧⇧ 闪电替换、⌥S 截图翻译。接上自己的 Key（GPT、Claude、Gemini 等）或本地模型即可使用，7 天免费试用，US$9 买断，无订阅、无需账号。按住 Fn 说话，松开即译成目标语言写入。',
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
    license: {
      opening: '正在打开收银台…',
      unavailable: '暂时无法付款，请稍后再试。',
      error: '没能打开付款页，请稍后再试。',
      pending: '正在确认付款，通常几秒钟…',
      ready: '谢谢购买！这是你的许可证密钥：',
      howTo:
        '在 umuo 的「设置 → 许可证」粘贴即可激活。密钥只在这里显示，1 小时内刷新还能看到，请妥善保存。',
      keyLabel: '许可证密钥',
      copy: '复制',
      copied: '已复制',
      failed: '没能取到密钥：请刷新页面重试，仍不行就把订单号发到 hello@umuo.app。',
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
      offer: '7 天免费试用，US$9 买断，[开源]，自带 API Key 或本地模型',
      requirement: 'macOS 14+，Apple Silicon',
      actionLabel: '下载 macOS 版',
      statusLabel: '预览版',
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
        'umuo 定价：7 天免费试用，全部功能；许可证 US$9 一次付清、不续费，最多 3 台 Mac，永久更新，14 天内可退款。',
      trial: {
        name: '试用',
        amount: 'US$0',
        cadence: '7 天，全部功能',
        items: [
          '划词、输入、截图与语音翻译，闪电替换',
          '不用注册，也不用填卡',
          '自带 API Key，或使用本地模型',
        ],
      },
      license: {
        name: 'umuo 许可证',
        amount: 'US$9',
        cadence: '一次付清，不续费',
        items: ['最多 3 台 Mac，可自行解绑换机', '永久更新', '购买 14 天内可全额退款'],
      },
      buy: '购买许可证',
      note: '付款与税费由 Waffo 处理，模型费用由你另付给供应商。收费版发布前已安装 umuo 的 Mac 可继续免费使用。源码公开，也可以自行编译。',
    },
    terms: {
      title: '服务条款',
      description: 'umuo 服务条款：软件许可、试用、许可证的购买与激活、退款、数据处理与联系方式。',
      updated: '最后更新：2026-12-23',
      sections: [
        {
          heading: '关于我们',
          body: 'umuo 由 umuo.app（位于日本，以下称「我们」）提供。本条款适用于 umuo macOS 应用、umuo.app 网站与 umuo 许可证的购买。使用或购买即表示你同意本条款。',
        },
        {
          heading: '软件许可',
          body: 'umuo 的源代码按 GPL-3.0 许可证发布。你对软件的使用、修改与分发权利以 GPL-3.0 为准，也可以自行从源码编译，本条款不限制这些权利。购买 umuo 许可证，买的是我们签名并经 Apple 公证的 App、自动更新与支持。',
        },
        {
          heading: '试用与老用户',
          body: '我们发布的 App 可以免费试用 7 天，包含全部功能，不用注册，也不用填写支付信息，从首次启动开始计算。试用到期后如果没有激活许可证，文字翻译、截图翻译与语音输入会停用，设置、翻译历史与更新仍可使用。在收费版发布前已安装 umuo 的 Mac 可继续免费使用，不用激活。',
        },
        {
          heading: '模型供应商',
          body: 'umuo 不提供 AI 模型或额度。你需要配置自己的 API Key 或本地模型，由此产生的费用与数据处理适用你与该供应商之间的约定。AI 译文可能有误，请在依赖之前自行核对。',
        },
        {
          heading: '许可证的购买与交付',
          body: 'umuo 许可证价格 US$9，一次付清，不自动续费，包含此后的全部更新；适用税费在结账时计算。付款由 Waffo 处理，我们不接触你的完整卡号。付款确认后，许可证密钥会立即显示在网页上，在 umuo 的「设置 → 许可证」粘贴即可激活。密钥首次显示后，领取页面只在 1 小时内可以再次查看；付款后 7 天内没有领取，就无法再显示。我们只保存密钥的哈希，无法找回遗失的密钥，请妥善保存。',
        },
        {
          heading: '激活与设备',
          body: '一个许可证最多同时在 3 台 Mac 上激活。换机时可以自行解绑旧设备，再激活新的 Mac。激活后，umuo 每 24 小时联网验证一次许可证；断网时可以继续使用 14 天。',
        },
        {
          heading: '退款',
          body: '购买之日起 14 天内，可以发邮件到 hello@umuo.app 申请全额退款，请附上订单号。款项按原支付方式退回。退款后许可证失效，已激活的 Mac 会回到未激活状态。法律赋予你的其他权利不受影响。',
        },
        {
          heading: '数据',
          body: '你翻译的内容不经过我们的服务器。购买时，邮箱、账单与支付信息由 Waffo 按其隐私政策处理；我们保存订单号、随机生成的买家标识、许可证状态、密钥的哈希，以及已激活设备的 ID、名称和激活时间。密钥原文为了供你领取，最多暂存 7 天。激活时，umuo 会把密钥、随机设备 ID 与电脑名称发送到 umuo.app；之后验证时发送密钥与设备 ID。服务器也会收到你的 IP 地址，用于短时限流，网站托管商 Cloudflare 也会产生访问日志。我们不出售个人信息。详见隐私政策。',
        },
        {
          heading: '免责与责任限制',
          body: '软件与网站按「现状」提供，不作任何明示或默示的保证。因我们的一般过失造成的损害，我们的总责任以你为 umuo 许可证支付的金额为限。这一上限不适用于故意或重大过失，也不适用于法律不允许限制的责任。',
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
          body: '翻译内容、设置和翻译历史都保存在你的 Mac 上，不会发给我们。截图在本机识别文字；语音录音在本机转写，转写后立即删除。翻译历史默认保留 90 天，可以在 umuo 里删除、修改保留天数或关闭。需要翻译的文字会从你的 Mac 直接发给你选择的模型供应商，并适用该供应商的隐私政策；使用本机上的模型时，文字不会离开你的 Mac。API Key 存在系统钥匙串里，只在调用时发给对应的供应商。许可证密钥、随机设备 ID、试用开始时间与激活记录也只存在系统钥匙串里。应用不含分析或遥测。',
        },
        {
          heading: '应用的其他联网',
          body: '检查和下载更新会连接 GitHub，首次使用语音时会从 Hugging Face 下载模型，这些服务会收到你的 IP 地址。激活许可证时，应用会向我们的服务器发送许可证密钥、随机生成的设备 ID 和电脑名称，电脑名称用来在设备列表里辨认。之后每 24 小时验证一次，发送密钥与设备 ID；断网时可以继续使用 14 天。解绑设备时也会发送密钥与该设备的 ID。没有输入过密钥时，应用不会因许可证联网。',
        },
        {
          heading: '网站',
          body: '网站不使用广告或分析追踪。手动切换语言时，会写入一个名为 umuo-lang 的 Cookie，保留一年；切换主题时，选择保存在你的浏览器里；购买后，领取码临时保存在当前标签页。访问网站时，服务器会收到你的 IP 地址、浏览器信息和访问的地址。IP 地址用于短时限流；访问日志保存在网站托管商 Cloudflare，最多 7 天。',
        },
        {
          heading: '购买与许可证',
          body: '付款由 Waffo 处理，邮箱、账单与支付信息由 Waffo 按其隐私政策收集。我们可以在 Waffo 后台查看订单与买家信息，用于处理退款和咨询，但看不到完整卡号。我们的服务器保存订单号、随机生成的买家标识、许可证状态、更新时间与密钥的哈希，以及每台已激活 Mac 的设备 ID、名称和激活时间，用于验证许可证和限制设备数量。密钥原文只为供你领取而暂存，最多 7 天。',
        },
        {
          heading: '共享、依据与保存期限',
          body: '我们不出售个人信息。除上述用途中的 Cloudflare 与 Waffo 之外，我们只在法律要求时提供数据。这些服务商可能在你所在的国家或地区以外处理数据。我们处理购买数据是为了履行与你的合同，处理日志与限流数据是基于保障网站安全的正当利益。许可证与设备记录会一直保存，以便你以后重新激活；解绑设备会删除该设备的记录；你发来的邮件只用于处理你的请求。',
        },
        {
          heading: '你的权利、变更与联系',
          body: '你可以要求查看、更正或删除我们持有的个人信息，也可以反对或限制我们处理。请发邮件到 hello@umuo.app，涉及购买时请附上订单号。删除许可证记录后，该密钥随即失效。你也可以向所在地的数据保护机构投诉。政策如有变更，会更新本页与上方日期。',
        },
      ],
    },
  },
}
