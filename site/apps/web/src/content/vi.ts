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
    shortcutBadge: 'Dùng bằng phím tắt',
    title: {
      before: 'Dịch những gì bạn ',
      words: ['thấy', 'viết', 'nói'],
      label: 'Dịch những gì bạn thấy, viết và nói',
    },
    subtitle:
      'Thay văn bản ngay trong ô nhập bằng bản dịch, hoặc nói để chèn bản dịch. Bạn cũng có thể dịch văn bản đã chọn và ảnh chụp màn hình.',
    providers: 'Các nhà cung cấp mô hình được hỗ trợ',
    pauseMotion: 'Tạm dừng hiệu ứng động',
    resumeMotion: 'Tiếp tục hiệu ứng động',
    demo: {
      label: 'Xem trước bản dịch',
      modes: [
        {
          id: 'write',
          hint: 'Nhấn ⇧ hai lần để xem lại cách thay văn bản bằng bản dịch.',
          name: 'Thay tức thì',
          keys: ['⇧', '⇧'],
          before: 'Mình họp lúc 3 giờ chiều mai được không?',
          beforeLang: 'vi',
          after: 'Could we do the meeting at 3 p.m. tomorrow?',
          afterLang: 'en',
          note: 'Bản dịch thay thế văn bản ngay trong ô nhập ban đầu. Nếu bạn chuyển sang ô khác hoặc hủy, văn bản gốc sẽ được giữ nguyên.',
        },
        {
          id: 'read',
          hint: 'Nhấn ⌥D để xem lại bản dịch của văn bản đã chọn.',
          name: 'Dịch đoạn chọn',
          keys: ['⌥', 'D'],
          before: 'The quick brown fox jumps over the lazy dog.',
          beforeLang: 'en',
          after: 'Con cáo nâu nhanh nhẹn nhảy qua con chó lười.',
          afterLang: 'vi',
        },
        {
          id: 'ocr',
          hint: 'Trên Mac, nhấn ⌥S rồi kéo để chọn vùng cần dịch.',
          name: 'Ảnh chụp',
          keys: ['⌥', 'S'],
          before: '終電は 23:40、2 番線から発車します。',
          beforeLang: 'ja',
          after: 'Chuyến tàu cuối rời sân ga số 2 lúc 23:40.',
          afterLang: 'vi',
        },
        {
          id: 'speak',
          hint: 'Giữ phím Fn trong lúc nói. Khi thả phím, bản dịch sẽ được chèn vào ô nhập.',
          name: 'Giọng nói',
          keys: ['Fn'],
          before: 'Ừm, kiểu là, mình dời cuộc họp sang thứ Sáu được không',
          beforeLang: 'vi',
          after: 'Could we move the meeting to Friday?',
          afterLang: 'en',
          note: 'Giọng nói được chuyển thành văn bản trên Mac. Lần đầu sử dụng, umuo tải mô hình nhận dạng giọng nói.',
        },
      ],
    },
    platform: {
      offer:
        'Miễn phí và [mã nguồn mở]. Dùng khóa API của bạn hoặc mô hình cục bộ, không cần tài khoản.',
      requirement: 'macOS 14 trở lên, chỉ chip Apple Silicon (dòng M)',
      actionLabel: 'Tải về cho macOS',
      statusLabel: 'Bản xem trước',
      note: 'Chưa được Apple công chứng. Nếu bị chặn: Quyền riêng tư & Bảo mật › “Vẫn mở”.',
      afterDownload: {
        title: 'Cài đặt và thiết lập umuo',
        fallback: 'Chưa tải xuống được? [Tải từ GitHub Releases]',
        steps: [
          'Mở tệp ảnh đĩa đã tải xuống rồi kéo umuo vào thư mục Ứng dụng.',
          'Nếu macOS chặn ở lần mở đầu tiên, vào Cài đặt hệ thống › Quyền riêng tư & Bảo mật và bấm “Vẫn mở”.',
          'Làm theo hướng dẫn để nhập khóa API của nhà cung cấp hoặc kết nối mô hình cục bộ. Hãy cấp quyền Trợ năng để dịch văn bản đã chọn.',
        ],
      },
    },
  },
}
