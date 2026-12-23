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
    title: '看見的、寫下的、\n說出口的，都能譯',
    subtitle:
      '直接把輸入欄位裡的文字換成譯文，也可以開口說話，讓譯文自動填入。選取文字或截圖也能翻譯。',
    providers: '支援的模型供應商',
    support: {
      offer:
        '功能全部免費、不鎖。喜歡的話可以[支持一下]（US$9，一次付清），會在 umuo 設定裡顯示「支持者」。',
      opening: '正在開啟收銀台…',
      unavailable: '付款暫未開放，請稍後再來。',
      error: '收銀台沒有開啟，請稍後再試。',
      pending: '正在確認付款，通常只要幾秒…',
      ready: '謝謝支持！這是你的支持者金鑰：',
      howTo:
        '在 umuo 的「設定 → 關於 → 支持 umuo」貼上即可啟用。金鑰只在這裡顯示一次，請妥善保存。',
      keyLabel: '支持者金鑰',
      copy: '複製',
      copied: '已複製',
      failed: '沒能取得金鑰：重新整理頁面再試，或查看付款確認信。',
    },
    demo: {
      label: '翻譯預覽',
      modes: [
        {
          id: 'write',
          hint: '連按兩下 ⇧，重播原地替換示範。',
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
          note: '語音會在 Mac 上轉成文字。第一次使用時需下載語音模型。',
        },
      ],
    },
    platform: {
      offer:
        '免費、[開源]，不需帳號。使用自己的 API 金鑰或本機模型，請求直連供應商，金鑰僅存系統鑰匙圈。',
      requirement: 'macOS 14+，僅支援 Apple Silicon（M 系列晶片），經 Apple 公證',
      actionLabel: '下載 macOS 版',
      statusLabel: '預覽版',
      copyLinkLabel: '複製連結，在 Mac 上開啟',
      copyLinkCopied: '已複製連結',
      afterDownload: {
        title: '安裝並設定 umuo',
        fallback: '下載沒開始？[前往 GitHub Releases 下載]',
        steps: [
          '打開下載的磁碟映像檔，把 umuo 拖到「應用程式」資料夾。',
          '依照畫面指示輸入模型供應商的 API 金鑰，或連接本機模型。翻譯選取的文字需授予輔助使用權限。',
        ],
      },
    },
  },
  pages: {
    pricing: {
      title: '定價',
      description:
        'umuo 定價：全部功能免費；可選的支持者授權 US$9，一次付清、不續費，由 Waffo 處理付款，14 天內可退款。',
      lead: 'umuo 的全部功能都免費。想支持開發的話，可以買一份支持者授權：付一次，不續費。',
      free: {
        name: 'umuo',
        amount: 'US$0',
        cadence: '免費，全部功能',
        items: [
          '劃詞、輸入、截圖與語音翻譯，閃電替換',
          '自備 API Key，或使用本機模型',
          '後續更新',
          '模型呼叫費用由你直接付給供應商',
        ],
      },
      supporter: {
        name: '支持者授權',
        amount: 'US$9',
        cadence: '一次付清，不續費',
        items: [
          '一組授權金鑰，付款後立即在網頁上領取',
          '啟用後，umuo 設定裡顯示「支持者」致謝',
          '支持 umuo 繼續開發',
          '不額外解鎖功能：功能本來就全部免費',
        ],
      },
      buy: '購買支持者授權',
      note: '付款由 Waffo 處理，稅費在結帳時按所在地區計算。購買 14 天內可全額退款。',
    },
    terms: {
      title: '服務條款',
      description: 'umuo 服務條款：軟體授權、支持者授權的購買與交付、退款、資料處理與聯絡方式。',
      updated: '最後更新：2026-12-22',
      sections: [
        {
          heading: '關於我們',
          body: 'umuo 由 umuo.app（位於日本，以下稱「我們」）提供。本條款適用於 umuo macOS 應用程式、umuo.app 網站與支持者授權的購買。使用或購買即表示你同意本條款。',
        },
        {
          heading: '軟體授權',
          body: 'umuo 免費提供，原始碼依 GPL-3.0 授權條款發布。你對軟體的使用、修改與散布權利以 GPL-3.0 為準，本條款不限制這些權利。',
        },
        {
          heading: '模型供應商',
          body: 'umuo 不提供 AI 模型或額度。你需要設定自己的 API Key 或本機模型，由此產生的費用與資料處理適用你與該供應商之間的約定。AI 譯文可能有誤，請在依賴之前自行核對。',
        },
        {
          heading: '支持者授權的購買與交付',
          body: '支持者授權為可選購買，價格 US$9，一次付清，不自動續費；適用稅費在結帳時計算。付款由 Waffo 處理，我們不接觸你的完整卡號。付款確認後，授權金鑰會立即顯示在網頁上，貼到 umuo 的設定裡即可啟用。授權用於顯示支持者標示，不解鎖額外功能。金鑰首次顯示後，領取頁面只在 1 小時內可以再次查看；付款後 7 天內沒有領取，就無法再顯示。我們只保存金鑰的雜湊值，無法找回遺失的金鑰，請妥善保存。',
        },
        {
          heading: '退款',
          body: '購買之日起 14 天內，可以寄信到 hello@umuo.app 申請全額退款，請附上訂單編號。款項依原付款方式退回，退款後金鑰不能再用於新的啟用。法律賦予你的其他權利不受影響。',
        },
        {
          heading: '資料',
          body: '你翻譯的內容不經過我們的伺服器。購買時，電子郵件、帳單與付款資訊由 Waffo 依其隱私權政策處理；我們保存訂單編號、隨機產生的買家識別碼、授權狀態與金鑰的雜湊值。金鑰原文為了供你領取，最多暫存 7 天。啟用時，umuo 會把金鑰傳送到 umuo.app 驗證，伺服器也會收到你的 IP 位址。IP 位址用於短時限流，網站代管商 Cloudflare 也會產生存取記錄。我們不出售個人資訊。',
        },
        {
          heading: '免責與責任限制',
          body: '軟體與網站按「現狀」提供，不作任何明示或默示的保證。因我們的一般過失造成的損害，我們的總責任以你為支持者授權支付的金額為限。這一上限不適用於故意或重大過失，也不適用於法律不允許限制的責任。',
        },
        {
          heading: '適用法律、變更與聯絡',
          body: '本條款適用日本法律，你所在地的強制性消費者保護規定仍然有效。條款如有變更，會更新本頁與上方日期；已完成的購買適用購買時的條款。如有問題，請寄信到 hello@umuo.app。',
        },
      ],
    },
    privacy: {
      title: '隱私權政策',
      description:
        'umuo 隱私權政策：應用程式與網站處理哪些資料、傳給誰、保存多久，以及如何查看或刪除。',
      updated: '最後更新：2026-12-23',
      sections: [
        {
          heading: '適用範圍',
          body: '本政策說明 umuo macOS 應用程式與 umuo.app 網站如何處理個人資訊。umuo 由 umuo.app（位於日本，以下稱「我們」）提供，使用時不需要帳號。',
        },
        {
          heading: 'umuo 應用程式',
          body: '翻譯內容、設定和翻譯記錄都保存在你的 Mac 上，不會傳給我們。截圖在本機辨識文字；語音錄音在本機轉寫，轉寫後立即刪除。翻譯記錄預設保留 90 天，可以在 umuo 裡刪除、修改保留天數或關閉。需要翻譯的文字會從你的 Mac 直接傳給你選擇的模型供應商，並適用該供應商的隱私權政策；使用本機上的模型時，文字不會離開你的 Mac。API Key 存在系統鑰匙圈裡，只在呼叫時傳給對應的供應商。應用程式不含分析或遙測。',
        },
        {
          heading: '應用程式的其他連線',
          body: '檢查和下載更新會連線到 GitHub，首次使用語音時會從 Hugging Face 下載模型，這些服務會收到你的 IP 位址。只有在你啟用支持者授權時，應用程式才會連線到我們的伺服器，並傳送授權金鑰。',
        },
        {
          heading: '網站',
          body: '網站不使用廣告或分析追蹤。手動切換語言時，會寫入一個名為 umuo-lang 的 Cookie，保留一年；切換主題時，選擇保存在你的瀏覽器裡；購買後，領取碼暫時保存在目前的分頁。造訪網站時，伺服器會收到你的 IP 位址、瀏覽器資訊和造訪的網址。IP 位址用於短時限流；存取記錄保存在網站代管商 Cloudflare，最多 7 天。',
        },
        {
          heading: '購買與支持者授權',
          body: '付款由 Waffo 處理，電子郵件、帳單與付款資訊由 Waffo 依其隱私權政策收集。我們可以在 Waffo 後台查看訂單與買家資訊，用於處理退款和諮詢，但看不到完整卡號。我們的伺服器保存訂單編號、隨機產生的買家識別碼、授權狀態、更新時間與金鑰的雜湊值，用於驗證啟用。金鑰原文只為供你領取而暫存，最多 7 天。',
        },
        {
          heading: '分享、依據與保存期限',
          body: '我們不出售個人資訊。除上述用途中的 Cloudflare 與 Waffo 之外，我們只在法律要求時提供資料。這些服務商可能在你所在的國家或地區以外處理資料。我們處理購買資料是為了履行與你的合約，處理記錄與限流資料是基於保障網站安全的正當利益。授權記錄會一直保存，以便你日後重新啟用；你寄來的郵件只用於處理你的請求。',
        },
        {
          heading: '你的權利、變更與聯絡',
          body: '你可以要求查看、更正或刪除我們持有的個人資訊，也可以反對或限制我們處理。請寄信到 hello@umuo.app，涉及購買時請附上訂單編號。刪除授權記錄後，該金鑰不能再用於啟用。你也可以向所在地的資料保護機關申訴。政策如有變更，會更新本頁與上方日期。',
        },
      ],
    },
  },
}
