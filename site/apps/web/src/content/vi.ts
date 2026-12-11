import type { SiteContent } from './types'

/**
 * Nội dung tiếng Việt. Cùng cấu trúc với zh-cn.ts; dữ kiện lấy từ docs/PRD.md (văn bản, ảnh chụp
 * màn hình và giọng nói; miễn phí, chỉ BYOK). Viết cho người đọc tiếng Việt, không dịch từng chữ.
 */
export const vi: SiteContent = {
  seo: {
    title: 'umuo – Dịch những gì bạn thấy, viết và nói trên Mac',
    description:
      'umuo dịch trong mọi ứng dụng trên Mac: ⌥D cho đoạn văn bản đã chọn, ⌥A để nhập và dịch, ⇧⇧ để thay ngay tại chỗ, ⌥S cho ảnh chụp màn hình. Dùng khóa API của riêng bạn (GPT, Claude, Gemini…) hoặc mô hình chạy cục bộ: miễn phí, không thuê bao, không cần tài khoản. Giữ Fn để nói, thả ra là bản dịch được nhập vào.',
    ogLocale: 'vi_VN',
  },
  nav: {
    languageLabel: 'Ngôn ngữ',
    skipToContent: 'Chuyển đến nội dung chính',
    themeLabel: 'Giao diện',
    themeToLight: 'Chuyển sang giao diện sáng',
    themeToDark: 'Chuyển sang giao diện tối',
  },
  hero: {
    title: 'Dịch những gì bạn thấy, viết và nói',
    subtitle:
      'Thay văn bản ngay trong ô nhập bằng bản dịch, hoặc nói để chèn bản dịch. Bạn cũng có thể dịch văn bản đã chọn và ảnh chụp màn hình.',
    providers: 'Các nhà cung cấp mô hình được hỗ trợ',
    demo: {
      label: 'Xem trước bản dịch',
      modes: [
        {
          id: 'write',
          hint: 'Nhấn ⇧ hai lần để xem lại cách thay văn bản bằng bản dịch.',
          name: 'Thay tức thì',
          keys: ['⇧', '⇧'],
          before: 'Lỗi thì tôi không nhận, nhưng bát đĩa tôi rửa cho.',
          beforeLang: 'vi',
          after: 'I won’t take the blame, but I’ll do the dishes.',
          afterLang: 'en',
          note: 'Bản dịch thay thế văn bản ngay trong ô nhập ban đầu. Nếu bạn chuyển sang ô khác hoặc hủy, văn bản gốc sẽ được giữ nguyên.',
        },
        {
          id: 'read',
          hint: 'Nhấn ⌥D để xem lại bản dịch của văn bản đã chọn.',
          name: 'Dịch đoạn chọn',
          keys: ['⌥', 'D'],
          before: 'This meeting could’ve been a sandwich.',
          beforeLang: 'en',
          after: 'Cuộc họp này đáng lẽ chỉ cần một ổ bánh mì là xong.',
          afterLang: 'vi',
        },
        {
          id: 'ocr',
          hint: 'Trên Mac, nhấn ⌥S rồi kéo để chọn vùng cần dịch.',
          name: 'Ảnh chụp',
          keys: ['⌥', 'S'],
          before: 'DO NOT FEED THE PRINTER AFTER MIDNIGHT.',
          beforeLang: 'en',
          after: 'Không cho máy in ăn sau nửa đêm.',
          afterLang: 'vi',
        },
        {
          id: 'speak',
          hint: 'Giữ phím Fn trong lúc nói. Khi thả phím, bản dịch sẽ được chèn vào ô nhập.',
          name: 'Giọng nói',
          keys: ['Fn'],
          before: 'Ừm, uống cà phê trước đã, rồi giả vờ là có kế hoạch.',
          beforeLang: 'vi',
          after: 'Coffee first. Pretend to have a plan later.',
          afterLang: 'en',
          note: 'Giọng nói được chuyển thành văn bản trên Mac. Lần đầu sử dụng, umuo tải mô hình nhận dạng giọng nói.',
        },
      ],
    },
    platform: {
      offer:
        'Miễn phí, [mã nguồn mở], không cần tài khoản. Dùng khóa API hoặc mô hình cục bộ: gửi thẳng tới nhà cung cấp, khóa lưu trong Keychain.',
      requirement: 'macOS 14 trở lên, chỉ Apple Silicon (dòng M), đã được Apple công chứng',
      actionLabel: 'Tải về cho macOS',
      statusLabel: 'Bản xem trước',
      copyLinkLabel: 'Sao chép liên kết cho Mac',
      copyLinkCopied: 'Đã sao chép liên kết',
      afterDownload: {
        title: 'Cài đặt và thiết lập umuo',
        fallback: 'Chưa tải xuống được? [Tải từ GitHub Releases]',
        steps: [
          'Mở tệp ảnh đĩa đã tải xuống rồi kéo umuo vào thư mục Ứng dụng.',
          'Làm theo hướng dẫn để nhập khóa API của nhà cung cấp hoặc kết nối mô hình cục bộ. Hãy cấp quyền Trợ năng để dịch văn bản đã chọn.',
        ],
      },
    },
  },
}
