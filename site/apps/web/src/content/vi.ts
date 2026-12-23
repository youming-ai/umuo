import type { SiteContent } from './types'

/**
 * Nội dung tiếng Việt. Cùng cấu trúc với zh-cn.ts; dữ kiện lấy từ docs/PRD.md (văn bản, ảnh chụp
 * màn hình và giọng nói; dùng thử 7 ngày rồi US$9, chỉ BYOK). Viết cho người đọc tiếng Việt, không dịch từng chữ.
 */
export const vi: SiteContent = {
  seo: {
    title: 'umuo – Dịch những gì bạn thấy, viết và nói trên Mac',
    description:
      'umuo dịch trong mọi ứng dụng trên Mac: ⌥D cho văn bản đã chọn, ⌥A để nhập và dịch, ⇧⇧ để thay ngay tại chỗ, ⌥S cho ảnh chụp màn hình. Dùng khóa API của bạn (GPT, Claude, Gemini…) hoặc mô hình cục bộ. Dùng thử miễn phí 7 ngày, sau đó US$9 trả một lần, không cần tài khoản. Giữ Fn để nói, thả ra là bản dịch được nhập vào.',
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
    titleCycle: { before: 'Dịch những gì bạn ', words: ['thấy', 'viết', 'nói'] },
    pauseTitle: 'Tạm dừng hiệu ứng tiêu đề',
    subtitle:
      'Trong mọi ứng dụng, một phím tắt biến văn bản của bạn thành bản dịch. Cả văn bản đã chọn, ảnh chụp và giọng nói.',
    providers: 'Các nhà cung cấp mô hình được hỗ trợ',
    license: {
      opening: 'Đang mở trang thanh toán…',
      unavailable: 'Hiện chưa thể thanh toán. Vui lòng thử lại sau.',
      error: 'Không mở được trang thanh toán. Vui lòng thử lại.',
      pending: 'Đang xác nhận thanh toán, thường chỉ vài giây…',
      ready: 'Cảm ơn bạn đã mua! Đây là mã giấy phép của bạn:',
      howTo:
        'Dán mã vào umuo tại Cài đặt → Giấy phép để kích hoạt. Mã chỉ hiện ở đây, hãy cất giữ cẩn thận.',
      keyLabel: 'Mã giấy phép',
      copy: 'Sao chép',
      copied: 'Đã sao chép',
      failed:
        'Không lấy được mã. Hãy tải lại trang; nếu vẫn không được, gửi mã đơn hàng đến hello@umuo.app.',
    },
    demo: {
      label: 'Xem trước bản dịch',
      modes: [
        {
          id: 'write',
          name: 'Thay tức thì',
          keys: ['⇧', '⇧'],
          before: 'Lỗi thì tôi không nhận, nhưng bát đĩa tôi rửa cho.',
          beforeLang: 'vi',
          after: 'I won’t take the blame, but I’ll do the dishes.',
          afterLang: 'en',
        },
        {
          id: 'read',
          name: 'Dịch đoạn chọn',
          keys: ['⌥', 'D'],
          before: 'This meeting could’ve been a sandwich.',
          beforeLang: 'en',
          after: 'Cuộc họp này đáng lẽ chỉ cần một ổ bánh mì là xong.',
          afterLang: 'vi',
        },
        {
          id: 'ocr',
          name: 'Ảnh chụp',
          keys: ['⌥', 'S'],
          before: 'DO NOT FEED THE PRINTER AFTER MIDNIGHT.',
          beforeLang: 'en',
          after: 'Không cho máy in ăn sau nửa đêm.',
          afterLang: 'vi',
        },
        {
          id: 'speak',
          name: 'Giọng nói',
          keys: ['Fn'],
          before: 'Ừm, uống cà phê trước đã, rồi giả vờ là có kế hoạch.',
          beforeLang: 'vi',
          after: 'Coffee first. Pretend to have a plan later.',
          afterLang: 'en',
        },
      ],
    },
    platform: {
      offer:
        'Dùng thử miễn phí 7 ngày, US$9 trả một lần. [Mã nguồn mở], dùng khóa API của bạn hoặc mô hình cục bộ',
      requirement: 'macOS 14 trở lên, Apple Silicon',
      actionLabel: 'Tải về cho macOS',
      statusLabel: 'Bản xem trước',
      afterDownload: {
        title: 'Cài đặt và thiết lập umuo',
        fallback: 'Chưa tải xuống được? [Tải từ GitHub Releases]',
        steps: [
          'Mở tệp ảnh đĩa đã tải xuống rồi kéo umuo vào thư mục Ứng dụng.',
          'Làm theo hướng dẫn để nhập khóa API của nhà cung cấp hoặc kết nối mô hình cục bộ.',
        ],
      },
    },
  },
  pages: {
    pricing: {
      title: 'Giá',
      description:
        'Giá umuo: dùng thử miễn phí 7 ngày với đủ tính năng; giấy phép US$9 trả một lần, không gia hạn, tối đa 3 máy Mac, cập nhật trọn đời, hoàn tiền trong 14 ngày.',
      trial: {
        name: 'Dùng thử',
        amount: 'US$0',
        cadence: '7 ngày, đủ tính năng',
        items: [
          'Dịch văn bản chọn, văn bản nhập, ảnh chụp màn hình và giọng nói, cùng Thay tức thì',
          'Không cần đăng ký, không cần thẻ',
          'Dùng khóa API của bạn hoặc mô hình cục bộ',
        ],
      },
      license: {
        name: 'Giấy phép umuo',
        amount: 'US$9',
        cadence: 'Trả một lần, không gia hạn',
        items: [
          'Tối đa 3 máy Mac, tự gỡ máy cũ để đổi máy',
          'Cập nhật trọn đời',
          'Hoàn tiền toàn bộ trong 14 ngày kể từ khi mua',
        ],
      },
      buy: 'Mua giấy phép',
      note: 'Waffo xử lý thanh toán và thuế; phí mô hình bạn trả riêng cho nhà cung cấp. Máy Mac đã cài umuo trước khi có bản trả phí vẫn được dùng miễn phí. Mã nguồn công khai, bạn cũng có thể tự biên dịch.',
    },
    terms: {
      title: 'Điều khoản dịch vụ',
      description:
        'Điều khoản dịch vụ của umuo: giấy phép phần mềm, dùng thử, mua và kích hoạt giấy phép, hoàn tiền, xử lý dữ liệu và liên hệ.',
      updated: 'Cập nhật lần cuối: 2026-12-23',
      sections: [
        {
          heading: 'Chúng tôi là ai',
          body: 'umuo do umuo.app, có trụ sở tại Nhật Bản (“chúng tôi”), cung cấp. Các điều khoản này áp dụng cho ứng dụng umuo trên macOS, trang web umuo.app và việc mua giấy phép umuo. Khi sử dụng hoặc mua, bạn đồng ý với các điều khoản này.',
        },
        {
          heading: 'Giấy phép phần mềm',
          body: 'Mã nguồn của umuo được phát hành theo GPL-3.0. Quyền sử dụng, sửa đổi và phân phối phần mềm của bạn tuân theo GPL-3.0, bạn cũng có thể tự biên dịch từ mã nguồn; các điều khoản này không hạn chế những quyền đó. Khi mua giấy phép umuo, bạn trả tiền cho ứng dụng do chúng tôi ký và được Apple công chứng, cập nhật tự động và hỗ trợ.',
        },
        {
          heading: 'Dùng thử và người dùng hiện có',
          body: 'Bạn có thể dùng thử miễn phí ứng dụng do chúng tôi phát hành trong 7 ngày với đủ tính năng, không cần đăng ký hay nhập thông tin thanh toán. Thời gian tính từ lần mở đầu tiên. Khi hết hạn dùng thử mà chưa kích hoạt giấy phép, dịch văn bản, dịch ảnh chụp màn hình và nhập bằng giọng nói sẽ ngừng hoạt động; cài đặt, lịch sử dịch và cập nhật vẫn dùng được. Máy Mac đã cài umuo trước khi bản trả phí phát hành vẫn được dùng miễn phí, không cần kích hoạt.',
        },
        {
          heading: 'Nhà cung cấp mô hình',
          body: 'umuo không cung cấp mô hình AI hay hạn mức sử dụng. Bạn tự thiết lập API key hoặc mô hình cục bộ; chi phí và việc xử lý dữ liệu theo thỏa thuận giữa bạn và nhà cung cấp đó. Bản dịch AI có thể sai, hãy kiểm tra trước khi dựa vào.',
        },
        {
          heading: 'Mua và nhận giấy phép',
          body: 'Giấy phép umuo có giá US$9, trả một lần, không tự động gia hạn và bao gồm mọi bản cập nhật về sau. Thuế áp dụng được tính khi thanh toán. Waffo xử lý thanh toán; chúng tôi không bao giờ thấy số thẻ đầy đủ của bạn. Ngay khi thanh toán được xác nhận, mã giấy phép hiện trên trang web; hãy dán vào umuo tại Cài đặt → Giấy phép để kích hoạt. Sau lần hiển thị đầu tiên, bạn chỉ có thể xem lại mã trên trang đó trong 1 giờ. Nếu bạn không nhận mã trong vòng 7 ngày sau khi thanh toán, mã sẽ không thể hiển thị được nữa. Chúng tôi chỉ lưu giá trị băm của mã và không thể khôi phục mã bị mất, vì vậy hãy giữ cẩn thận.',
        },
        {
          heading: 'Kích hoạt và thiết bị',
          body: 'Một giấy phép có thể kích hoạt cùng lúc trên tối đa 3 máy Mac. Khi đổi máy, bạn tự gỡ máy cũ rồi kích hoạt máy mới. Sau khi kích hoạt, umuo kết nối mạng để xác minh giấy phép mỗi 24 giờ; khi không có mạng, bạn vẫn dùng tiếp được 14 ngày.',
        },
        {
          heading: 'Hoàn tiền',
          body: 'Trong vòng 14 ngày kể từ khi mua, hãy gửi email kèm mã đơn hàng đến hello@umuo.app để được hoàn tiền toàn bộ. Tiền được trả về phương thức thanh toán ban đầu. Sau khi hoàn tiền, giấy phép hết hiệu lực và các máy Mac đã kích hoạt trở về trạng thái chưa kích hoạt. Các quyền khác của bạn theo pháp luật không bị ảnh hưởng.',
        },
        {
          heading: 'Dữ liệu',
          body: 'Nội dung bạn dịch không bao giờ đi qua máy chủ của chúng tôi. Khi mua, Waffo xử lý email, thông tin hóa đơn và thanh toán theo chính sách quyền riêng tư của họ. Chúng tôi lưu mã đơn hàng, mã người mua tạo ngẫu nhiên, trạng thái giấy phép, giá trị băm của mã giấy phép, cùng ID, tên và thời điểm kích hoạt của từng thiết bị đã kích hoạt. Bản gốc của mã được giữ tối đa 7 ngày để bạn nhận. Khi kích hoạt, umuo gửi mã giấy phép, ID thiết bị ngẫu nhiên và tên máy tính đến umuo.app; những lần xác minh sau gửi mã giấy phép và ID thiết bị. Máy chủ cũng nhận được địa chỉ IP của bạn, dùng để giới hạn yêu cầu trong thời gian ngắn, và đơn vị lưu trữ web Cloudflare cũng ghi nhật ký truy cập. Chúng tôi không bán thông tin cá nhân. Xem chi tiết trong Chính sách quyền riêng tư.',
        },
        {
          heading: 'Bảo đảm và trách nhiệm',
          body: 'Phần mềm và trang web được cung cấp “nguyên trạng”, không kèm bảo đảm nào, dù rõ ràng hay ngụ ý. Đối với thiệt hại do lỗi vô ý thông thường của chúng tôi, tổng trách nhiệm của chúng tôi giới hạn ở số tiền bạn đã trả cho giấy phép umuo. Giới hạn này không áp dụng khi có lỗi cố ý hoặc vô ý nghiêm trọng, hay với trách nhiệm mà pháp luật không cho phép giới hạn.',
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
          body: 'Nội dung bạn dịch, cài đặt và lịch sử dịch được lưu trên máy Mac của bạn và không được gửi cho chúng tôi. Chữ trong ảnh chụp màn hình được nhận dạng ngay trên máy Mac. Bản ghi âm giọng nói được chuyển thành văn bản trên máy Mac rồi xóa ngay sau đó. Lịch sử dịch mặc định được lưu 90 ngày; bạn có thể xóa, đổi số ngày lưu hoặc tắt trong umuo. Văn bản cần dịch được gửi thẳng từ máy Mac của bạn đến nhà cung cấp mô hình bạn đã chọn và tuân theo chính sách quyền riêng tư của họ. Khi dùng mô hình chạy trên máy Mac, văn bản không rời khỏi máy. API Key được lưu trong Chuỗi khóa của hệ thống và chỉ được gửi đến nhà cung cấp tương ứng khi có yêu cầu. Mã giấy phép, ID thiết bị ngẫu nhiên, thời điểm bắt đầu dùng thử và bản ghi kích hoạt cũng chỉ được lưu trong Chuỗi khóa. Ứng dụng không có công cụ phân tích hay đo lường từ xa.',
        },
        {
          heading: 'Các kết nối khác của ứng dụng',
          body: 'Việc kiểm tra và tải bản cập nhật kết nối đến GitHub, và lần đầu dùng giọng nói sẽ tải một mô hình từ Hugging Face. Các dịch vụ này nhận được địa chỉ IP của bạn. Khi bạn kích hoạt giấy phép, ứng dụng gửi đến máy chủ của chúng tôi mã giấy phép, ID thiết bị tạo ngẫu nhiên và tên máy tính; tên máy tính giúp nhận ra từng máy trong danh sách thiết bị. Sau đó, ứng dụng xác minh mỗi 24 giờ, gửi mã giấy phép và ID thiết bị; khi không có mạng, bạn vẫn dùng tiếp được 14 ngày. Khi gỡ một thiết bị, ứng dụng cũng gửi mã giấy phép và ID của thiết bị đó. Nếu bạn chưa từng nhập mã, ứng dụng không kết nối mạng vì giấy phép.',
        },
        {
          heading: 'Trang web',
          body: 'Trang web không dùng công cụ theo dõi để quảng cáo hay phân tích. Khi bạn đổi ngôn ngữ, chúng tôi lưu một cookie tên umuo-lang trong một năm. Khi bạn đổi giao diện sáng hoặc tối, lựa chọn được lưu trong trình duyệt. Sau khi mua, mã nhận được lưu tạm trong thẻ hiện tại. Khi bạn truy cập, máy chủ nhận được địa chỉ IP, thông tin trình duyệt và địa chỉ được yêu cầu. Địa chỉ IP được dùng để giới hạn yêu cầu trong thời gian ngắn. Nhật ký truy cập được lưu tại đơn vị lưu trữ web Cloudflare, tối đa 7 ngày.',
        },
        {
          heading: 'Mua hàng và giấy phép',
          body: 'Waffo xử lý thanh toán và thu thập email, thông tin hóa đơn và thanh toán theo chính sách quyền riêng tư của họ. Để xử lý hoàn tiền và câu hỏi, chúng tôi có thể xem thông tin đơn hàng và người mua trong trang quản lý Waffo, nhưng không bao giờ thấy số thẻ đầy đủ của bạn. Máy chủ của chúng tôi lưu mã đơn hàng, mã người mua tạo ngẫu nhiên, trạng thái giấy phép, thời điểm cập nhật và giá trị băm của mã giấy phép, cùng ID thiết bị, tên và thời điểm kích hoạt của từng máy Mac đã kích hoạt, để xác minh giấy phép và giới hạn số thiết bị. Bản gốc của mã chỉ được giữ tối đa 7 ngày để bạn nhận.',
        },
        {
          heading: 'Chia sẻ, cơ sở pháp lý và thời gian lưu',
          body: 'Chúng tôi không bán thông tin cá nhân. Ngoài Cloudflare và Waffo cho các mục đích nêu trên, chúng tôi chỉ cung cấp dữ liệu khi pháp luật yêu cầu. Các đơn vị này có thể xử lý dữ liệu bên ngoài quốc gia hoặc khu vực của bạn. Chúng tôi xử lý dữ liệu mua hàng để thực hiện hợp đồng với bạn, và xử lý dữ liệu nhật ký cùng giới hạn yêu cầu dựa trên lợi ích chính đáng là bảo vệ an toàn cho trang web. Hồ sơ giấy phép và thiết bị được lưu không thời hạn để bạn có thể kích hoạt lại sau này; khi gỡ một thiết bị, hồ sơ của thiết bị đó sẽ bị xóa. Email bạn gửi chỉ được dùng để xử lý yêu cầu của bạn.',
        },
        {
          heading: 'Quyền của bạn, thay đổi và liên hệ',
          body: 'Bạn có thể yêu cầu xem, sửa hoặc xóa thông tin cá nhân mà chúng tôi đang giữ, cũng như phản đối hoặc hạn chế việc xử lý. Hãy gửi email đến hello@umuo.app, kèm mã đơn hàng nếu liên quan đến giao dịch mua. Khi hồ sơ giấy phép đã bị xóa, mã đó sẽ hết hiệu lực. Bạn cũng có thể khiếu nại với cơ quan bảo vệ dữ liệu nơi bạn sống. Nếu chính sách thay đổi, chúng tôi sẽ cập nhật trang này và ngày ở trên.',
        },
      ],
    },
  },
}
