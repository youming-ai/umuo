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
    support: {
      offer:
        'Mọi tính năng đều miễn phí và không bị khóa. Nếu thích umuo, bạn có thể [ủng hộ] (US$9, trả một lần) và nhận huy hiệu Người ủng hộ trong Cài đặt.',
      opening: 'Đang mở trang thanh toán…',
      unavailable: 'Thanh toán chưa mở. Vui lòng quay lại sau.',
      error: 'Không mở được trang thanh toán. Vui lòng thử lại.',
      pending: 'Đang xác nhận thanh toán, thường chỉ vài giây…',
      ready: 'Cảm ơn bạn! Đây là khóa người ủng hộ của bạn:',
      howTo:
        'Dán khóa vào umuo tại Cài đặt → Giới thiệu → Ủng hộ umuo. Khóa chỉ hiện ở đây, hãy cất giữ cẩn thận.',
      keyLabel: 'Khóa người ủng hộ',
      copy: 'Sao chép',
      copied: 'Đã sao chép',
      failed: 'Không lấy được khóa. Hãy tải lại trang hoặc xem email xác nhận thanh toán.',
    },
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
  pages: {
    pricing: {
      title: 'Giá',
      description:
        'Giá umuo: mọi tính năng đều miễn phí. Giấy phép ủng hộ là tùy chọn, US$9 trả một lần, không gia hạn, thanh toán qua Waffo, hoàn tiền trong 14 ngày.',
      lead: 'Mọi tính năng của umuo đều miễn phí. Nếu muốn ủng hộ việc phát triển, bạn có thể mua giấy phép ủng hộ: trả một lần, không gia hạn.',
      free: {
        name: 'umuo',
        amount: 'US$0',
        cadence: 'Miễn phí, đủ tính năng',
        items: [
          'Dịch văn bản chọn, văn bản nhập, ảnh chụp màn hình và giọng nói, cùng thay thế nhanh',
          'Dùng API key của bạn hoặc mô hình cục bộ',
          'Các bản cập nhật sau này',
          'Phí dùng mô hình trả trực tiếp cho nhà cung cấp',
        ],
      },
      supporter: {
        name: 'Giấy phép ủng hộ',
        amount: 'US$9',
        cadence: 'Trả một lần, không gia hạn',
        items: [
          'Một mã giấy phép, hiện ngay trên trang web sau khi thanh toán',
          'Lời cảm ơn trong phần cài đặt umuo sau khi kích hoạt',
          'Ủng hộ việc tiếp tục phát triển umuo',
          'Không mở thêm tính năng: tất cả vốn đã miễn phí',
        ],
      },
      buy: 'Mua giấy phép ủng hộ',
      note: 'Waffo xử lý thanh toán. Thuế được tính khi thanh toán theo khu vực của bạn. Hoàn tiền toàn bộ trong 14 ngày kể từ khi mua.',
    },
    terms: {
      title: 'Điều khoản dịch vụ',
      description:
        'Điều khoản dịch vụ của umuo: giấy phép phần mềm, mua và nhận giấy phép ủng hộ, hoàn tiền, xử lý dữ liệu và liên hệ.',
      updated: 'Cập nhật lần cuối: 2026-12-22',
      sections: [
        {
          heading: 'Chúng tôi là ai',
          body: 'umuo do umuo.app, có trụ sở tại Nhật Bản (“chúng tôi”), cung cấp. Các điều khoản này áp dụng cho ứng dụng umuo trên macOS, trang web umuo.app và việc mua giấy phép ủng hộ. Khi sử dụng hoặc mua, bạn đồng ý với các điều khoản này.',
        },
        {
          heading: 'Giấy phép phần mềm',
          body: 'umuo được cung cấp miễn phí và mã nguồn phát hành theo GPL-3.0. Quyền sử dụng, sửa đổi và phân phối phần mềm của bạn tuân theo GPL-3.0; các điều khoản này không hạn chế những quyền đó.',
        },
        {
          heading: 'Nhà cung cấp mô hình',
          body: 'umuo không cung cấp mô hình AI hay hạn mức sử dụng. Bạn tự thiết lập API key hoặc mô hình cục bộ; chi phí và việc xử lý dữ liệu theo thỏa thuận giữa bạn và nhà cung cấp đó. Bản dịch AI có thể sai, hãy kiểm tra trước khi dựa vào.',
        },
        {
          heading: 'Mua và nhận giấy phép ủng hộ',
          body: 'Giấy phép ủng hộ là khoản mua tùy chọn giá US$9, trả một lần, không tự động gia hạn. Thuế áp dụng được tính khi thanh toán. Waffo xử lý thanh toán; chúng tôi không bao giờ thấy số thẻ đầy đủ của bạn. Ngay khi thanh toán được xác nhận, mã giấy phép hiện trên trang web; hãy dán vào phần cài đặt của umuo để kích hoạt. Giấy phép chỉ hiển thị dấu hiệu người ủng hộ, không mở thêm tính năng. Sau lần hiển thị đầu tiên, bạn chỉ có thể xem lại mã trên trang đó trong 1 giờ. Nếu bạn không nhận mã trong vòng 7 ngày sau khi thanh toán, mã sẽ không thể hiển thị được nữa. Chúng tôi chỉ lưu giá trị băm của mã và không thể khôi phục mã bị mất, vì vậy hãy giữ cẩn thận.',
        },
        {
          heading: 'Hoàn tiền',
          body: 'Trong vòng 14 ngày kể từ khi mua, hãy gửi email kèm mã đơn hàng đến hello@umuo.app để được hoàn tiền toàn bộ. Tiền được trả về phương thức thanh toán ban đầu và mã không thể dùng để kích hoạt mới. Các quyền khác của bạn theo pháp luật không bị ảnh hưởng.',
        },
        {
          heading: 'Dữ liệu',
          body: 'Nội dung bạn dịch không bao giờ đi qua máy chủ của chúng tôi. Khi mua, Waffo xử lý email, thông tin hóa đơn và thanh toán theo chính sách quyền riêng tư của họ. Chúng tôi lưu mã đơn hàng, mã người mua tạo ngẫu nhiên, trạng thái giấy phép và giá trị băm của mã. Bản gốc của mã được giữ tối đa 7 ngày để bạn nhận. Khi kích hoạt, umuo gửi mã đến umuo.app để xác minh, và máy chủ của chúng tôi cũng nhận được địa chỉ IP của bạn. Địa chỉ IP được dùng để giới hạn yêu cầu trong thời gian ngắn, và đơn vị lưu trữ web Cloudflare cũng ghi nhật ký truy cập. Chúng tôi không bán thông tin cá nhân.',
        },
        {
          heading: 'Bảo đảm và trách nhiệm',
          body: 'Phần mềm và trang web được cung cấp “nguyên trạng”, không kèm bảo đảm nào, dù rõ ràng hay ngụ ý. Đối với thiệt hại do lỗi vô ý thông thường của chúng tôi, tổng trách nhiệm của chúng tôi giới hạn ở số tiền bạn đã trả cho giấy phép ủng hộ. Giới hạn này không áp dụng khi có lỗi cố ý hoặc vô ý nghiêm trọng, hay với trách nhiệm mà pháp luật không cho phép giới hạn.',
        },
        {
          heading: 'Luật áp dụng, thay đổi và liên hệ',
          body: 'Các điều khoản này tuân theo pháp luật Nhật Bản; các quy định bắt buộc về bảo vệ người tiêu dùng nơi bạn sống vẫn có hiệu lực. Nếu có thay đổi, chúng tôi sẽ cập nhật trang này và ngày ở trên. Giao dịch đã hoàn tất áp dụng điều khoản tại thời điểm mua. Có câu hỏi? Gửi email đến hello@umuo.app.',
        },
      ],
    },
    privacy: {
      title: 'Chính sách quyền riêng tư',
      description:
        'Chính sách quyền riêng tư của umuo: ứng dụng và trang web xử lý dữ liệu gì, gửi cho ai, lưu bao lâu, và cách xem hoặc xóa.',
      updated: 'Cập nhật lần cuối: 2026-12-23',
      sections: [
        {
          heading: 'Phạm vi',
          body: 'Chính sách này giải thích cách ứng dụng umuo cho macOS và trang web umuo.app xử lý thông tin cá nhân. umuo do umuo.app, có trụ sở tại Nhật Bản (“chúng tôi”), cung cấp. Bạn không cần tài khoản để sử dụng.',
        },
        {
          heading: 'Ứng dụng umuo',
          body: 'Nội dung bạn dịch, cài đặt và lịch sử dịch được lưu trên máy Mac của bạn và không được gửi cho chúng tôi. Chữ trong ảnh chụp màn hình được nhận dạng ngay trên máy Mac. Bản ghi âm giọng nói được chuyển thành văn bản trên máy Mac rồi xóa ngay sau đó. Lịch sử dịch mặc định được lưu 90 ngày; bạn có thể xóa, đổi số ngày lưu hoặc tắt trong umuo. Văn bản cần dịch được gửi thẳng từ máy Mac của bạn đến nhà cung cấp mô hình bạn đã chọn và tuân theo chính sách quyền riêng tư của họ. Khi dùng mô hình chạy trên máy Mac, văn bản không rời khỏi máy. API Key được lưu trong Chuỗi khóa của hệ thống và chỉ được gửi đến nhà cung cấp tương ứng khi có yêu cầu. Ứng dụng không có công cụ phân tích hay đo lường từ xa.',
        },
        {
          heading: 'Các kết nối khác của ứng dụng',
          body: 'Việc kiểm tra và tải bản cập nhật kết nối đến GitHub, và lần đầu dùng giọng nói sẽ tải một mô hình từ Hugging Face. Các dịch vụ này nhận được địa chỉ IP của bạn. Ứng dụng chỉ kết nối đến máy chủ của chúng tôi khi bạn kích hoạt giấy phép ủng hộ, và gửi mã giấy phép.',
        },
        {
          heading: 'Trang web',
          body: 'Trang web không dùng công cụ theo dõi để quảng cáo hay phân tích. Khi bạn đổi ngôn ngữ, chúng tôi lưu một cookie tên umuo-lang trong một năm. Khi bạn đổi giao diện sáng hoặc tối, lựa chọn được lưu trong trình duyệt. Sau khi mua, mã nhận được lưu tạm trong thẻ hiện tại. Khi bạn truy cập, máy chủ nhận được địa chỉ IP, thông tin trình duyệt và địa chỉ được yêu cầu. Địa chỉ IP được dùng để giới hạn yêu cầu trong thời gian ngắn. Nhật ký truy cập được lưu tại đơn vị lưu trữ web Cloudflare, tối đa 7 ngày.',
        },
        {
          heading: 'Mua hàng và giấy phép ủng hộ',
          body: 'Waffo xử lý thanh toán và thu thập email, thông tin hóa đơn và thanh toán theo chính sách quyền riêng tư của họ. Để xử lý hoàn tiền và câu hỏi, chúng tôi có thể xem thông tin đơn hàng và người mua trong trang quản lý Waffo, nhưng không bao giờ thấy số thẻ đầy đủ của bạn. Máy chủ của chúng tôi lưu mã đơn hàng, mã người mua tạo ngẫu nhiên, trạng thái giấy phép, thời điểm cập nhật và giá trị băm của mã giấy phép để xác minh việc kích hoạt. Bản gốc của mã chỉ được giữ tối đa 7 ngày để bạn nhận.',
        },
        {
          heading: 'Chia sẻ, cơ sở pháp lý và thời gian lưu',
          body: 'Chúng tôi không bán thông tin cá nhân. Ngoài Cloudflare và Waffo cho các mục đích nêu trên, chúng tôi chỉ cung cấp dữ liệu khi pháp luật yêu cầu. Các đơn vị này có thể xử lý dữ liệu bên ngoài quốc gia hoặc khu vực của bạn. Chúng tôi xử lý dữ liệu mua hàng để thực hiện hợp đồng với bạn, và xử lý dữ liệu nhật ký cùng giới hạn yêu cầu dựa trên lợi ích chính đáng là bảo vệ an toàn cho trang web. Hồ sơ giấy phép được lưu không thời hạn để bạn có thể kích hoạt lại sau này. Email bạn gửi chỉ được dùng để xử lý yêu cầu của bạn.',
        },
        {
          heading: 'Quyền của bạn, thay đổi và liên hệ',
          body: 'Bạn có thể yêu cầu xem, sửa hoặc xóa thông tin cá nhân mà chúng tôi đang giữ, cũng như phản đối hoặc hạn chế việc xử lý. Hãy gửi email đến hello@umuo.app, kèm mã đơn hàng nếu liên quan đến giao dịch mua. Khi hồ sơ giấy phép đã bị xóa, mã đó không thể kích hoạt được nữa. Bạn cũng có thể khiếu nại với cơ quan bảo vệ dữ liệu nơi bạn sống. Nếu chính sách thay đổi, chúng tôi sẽ cập nhật trang này và ngày ở trên.',
        },
      ],
    },
  },
}
