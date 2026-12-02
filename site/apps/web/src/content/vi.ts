import type { SiteContent } from './types'

/**
 * Nội dung tiếng Việt. Cùng cấu trúc với zh-cn.ts; dữ kiện lấy từ docs/PRD.md (văn bản, ảnh chụp
 * màn hình và giọng nói; miễn phí, chỉ BYOK). Viết cho người đọc tiếng Việt, không dịch từng chữ.
 */
export const vi: SiteContent = {
  seo: {
    title: 'umuo – Dịch những gì bạn thấy, viết và nói trên Mac',
    description:
      'umuo dịch trong mọi ứng dụng trên Mac: ⌃⌃ cho đoạn văn bản đã chọn, ⌃⌃ khi chưa chọn gì để nhập và dịch, ⌥⌥ để thay ngay tại chỗ, ⌥⌘O cho ảnh chụp màn hình. Dùng khóa API của riêng bạn (GPT, Claude, Gemini…) hoặc mô hình chạy cục bộ: miễn phí, không thuê bao, không cần tài khoản. Có cả nhập liệu bằng giọng nói.',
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
    subtitle: 'Dịch đoạn chọn hoặc ảnh chụp, thay văn bản ngay tại chỗ, hoặc nói để nhập bản dịch.',
    providers: 'Các nhà cung cấp mô hình được hỗ trợ',
    pauseMotion: 'Tạm dừng hiệu ứng động',
    resumeMotion: 'Tiếp tục hiệu ứng động',
    demo: {
      label: 'Xem trước bản dịch',
      modes: [
        {
          id: 'write',
          hint: 'Nhấn ⌥ hai lần trên trang này để thử',
          name: 'Thay tức thì',
          keys: ['⌥', '⌥'],
          before: 'Mình họp lúc 3 giờ chiều mai được không?',
          beforeLang: 'vi',
          after: 'Could we do the meeting at 3 p.m. tomorrow?',
          afterLang: 'en',
          note: 'Chỉ thay trong đúng ô nhập đó; lỗi hoặc hủy thì văn bản gốc giữ nguyên.',
        },
        {
          id: 'read',
          hint: 'Nhấn ⌃ hai lần trên trang này để thử',
          name: 'Dịch đoạn chọn',
          keys: ['⌃', '⌃'],
          before: 'The quick brown fox jumps over the lazy dog.',
          beforeLang: 'en',
          after: 'Con cáo nâu nhanh nhẹn nhảy qua con chó lười.',
          afterLang: 'vi',
        },
        {
          id: 'ocr',
          hint: 'Dịch ảnh chụp chạy ngay trên Mac: nhấn ⌥⌘O rồi kéo chọn vùng',
          name: 'Ảnh chụp',
          keys: ['⌥', '⌘', 'O'],
          before: '終電は 23:40、2 番線から発車します。',
          beforeLang: 'ja',
          after: 'Chuyến tàu cuối rời sân ga số 2 lúc 23:40.',
          afterLang: 'vi',
        },
        {
          id: 'speak',
          hint: 'Nhấn ⌘ phải, nói, nhấn lần nữa để dịch; giữ Fn để chỉnh câu gọn trong cùng ngôn ngữ',
          name: 'Giọng nói',
          keys: ['⌘ phải'],
          before: 'Ừm, kiểu là, mình dời cuộc họp sang thứ Sáu được không',
          beforeLang: 'vi',
          after: 'Could we move the meeting to Friday?',
          afterLang: 'en',
          note: 'Giọng nói được chuyển thành chữ ngay trên Mac; lần đầu dùng sẽ tải mô hình giọng nói khoảng 560 MB.',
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
        title: 'Đã bắt đầu tải về. Tiếp theo:',
        fallback: 'Chưa thấy tải? [Tải từ GitHub Releases]',
        steps: [
          'Mở tệp vừa tải và kéo umuo vào thư mục Ứng dụng.',
          'Nếu macOS chặn ở lần mở đầu tiên, vào Cài đặt hệ thống › Quyền riêng tư & Bảo mật và bấm “Vẫn mở”.',
          'Làm theo hướng dẫn để chọn nhà cung cấp mô hình và nhập khóa API. Dịch đoạn chọn cần cấp quyền Trợ năng.',
        ],
      },
    },
  },
}
