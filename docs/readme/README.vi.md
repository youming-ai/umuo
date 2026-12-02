# umuo

<div align="center">

**Công cụ dịch và nhập bằng giọng nói cho macOS · Miễn phí, mã nguồn mở · Dùng khóa API của riêng bạn**

macOS 14+ · Apple Silicon · Swift + SwiftUI + AppKit · Lõi Rust dùng chung · Chỉ BYOK · Giấy phép MIT

[简体中文](../../README.md) · [English](README.en.md) · [繁體中文](README.zh-TW.md) · [日本語](README.ja.md) · [한국어](README.ko.md) · [Français](README.fr.md) · [Deutsch](README.de.md) · [Español](README.es.md) · **Tiếng Việt**

[Trang web](https://umuo.app) · [Tải về (Apple Silicon)](https://umuo.app/download/macos) · [Mọi phiên bản](https://github.com/youming-ai/umuo/releases) · [Hướng dẫn đóng góp](../../CONTRIBUTING.md)

[![Release](https://img.shields.io/github/v/release/youming-ai/umuo?label=release)](https://github.com/youming-ai/umuo/releases/latest)
[![CI](https://github.com/youming-ai/umuo/actions/workflows/ci.yml/badge.svg)](https://github.com/youming-ai/umuo/actions/workflows/ci.yml)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](../../LICENSE)
![Platform](https://img.shields.io/badge/platform-macOS%2014%2B%20%C2%B7%20Apple%20Silicon-lightgrey)

</div>

---

## Tính năng

| Tính năng | Phím tắt mặc định | Mô tả |
| --- | --- | --- |
| Dịch đoạn chọn | ⌃⌃ | Chọn văn bản, bản dịch hiện trong bảng nổi cạnh con trỏ |
| Thay tức thì | ⌥⌥ | Thay văn bản trong ô nhập bằng bản dịch ngay tại chỗ |
| Dịch văn bản | ⌃⌃ khi chưa chọn gì | Mở cửa sổ nhập nhỏ: gõ, dịch, rồi sao chép hoặc dán trở lại |
| Dịch ảnh chụp màn hình | ⌥⌘O | Kéo chọn vùng màn hình, Apple Vision nhận dạng chữ ngay trên Mac rồi dịch |
| Nhập bằng giọng nói | Giữ Fn | Nói xong, lời nói được chỉnh thành văn bản gọn gàng và ghi vào ô nhập |
| Dịch giọng nói | Giữ ⌘ phải | Nói xong, lời nói được dịch sang ngôn ngữ đích và ghi vào ô nhập |

Mọi phím tắt đều đổi được trong Cài đặt. umuo miễn phí; bạn dùng khóa API của riêng mình, mô hình trả phí do nhà cung cấp tính tiền trực tiếp.

## Cài đặt

Trên máy Mac Apple Silicon (macOS 14+), [tải bộ cài](https://umuo.app/download/macos), mở `umuo-v<phiên bản>.dmg` và kéo umuo vào thư mục Ứng dụng.

Bộ cài chưa được Apple công chứng. Nếu macOS chặn lần mở đầu tiên, vào Cài đặt hệ thống › Quyền riêng tư & Bảo mật và chọn “Vẫn mở”. Sau đó, cứ cập nhật ngay trong ứng dụng.

Sau mỗi lần cập nhật, macOS sẽ hỏi bạn một lần để cho phiên bản mới đọc khóa đã lưu. Khóa vẫn còn, không cần nhập lại; trong hộp thoại hệ thống hãy chọn “Luôn cho phép”.

## Bắt đầu

1. Mở umuo, chọn nhà cung cấp trong Cài đặt › Công cụ dịch và lưu khóa API. Với mô hình cục bộ, nhập điểm cuối và tên mô hình.
2. Cấp quyền theo hướng dẫn: **Trợ năng** (đọc và ghi văn bản) và **Giám sát đầu vào** (⌃⌃, ⌥⌥ cùng các phím tắt giọng nói Fn, ⌘ phải). Dịch ảnh chụp màn hình cần thêm **Ghi màn hình**, giọng nói cần thêm **Micrô**.
3. Chọn văn bản trong bất kỳ ứng dụng nào và nhấn Control hai lần (⌃⌃).

Lần đầu dùng giọng nói, umuo tải về từ Hugging Face một mô hình chuyển giọng nói thành chữ khoảng 560 MB, chạy ngay trên máy.

Nếu đã cài [PopClip](https://www.popclip.app/) (2024.12+), chạy `open scripts/popclip/umuo.popclipext` để cài tiện ích mở rộng, rồi chọn văn bản và bấm biểu tượng umuo để dịch.

## Quyền riêng tư

- Khóa API của mô hình chỉ lưu trong Chuỗi khóa hệ thống. Yêu cầu đi thẳng từ máy bạn tới điểm cuối bạn cấu hình; máy chủ của umuo không bao giờ nhận được nội dung hay khóa của bạn.
- Bản ghi âm được chuyển thành chữ ngay trên máy và xóa ngay sau đó; âm thanh không bao giờ được tải lên. Việc chỉnh gọn và dịch dùng mô hình văn bản bạn cấu hình, nên với mô hình đám mây, văn bản đã chuyển sẽ được gửi tới nhà cung cấp đó.
- Lịch sử dịch nằm trên máy bạn; bạn có thể tìm kiếm, xóa, đặt số ngày lưu giữ hoặc tắt hẳn.
- Mặc định không thu thập dữ liệu đo lường nội dung.

## Tự build từ mã nguồn

Cần máy Mac Apple Silicon, macOS 14+, Xcode 26 (hoặc Command Line Tools có macOS 26 SDK), [rustup](https://rustup.rs) và [Bun](https://bun.sh). Phiên bản được cố định trong `rust-toolchain.toml` và `package.json`.

```bash
bun install
bun run dev:macos              # build và chạy ứng dụng (bản phát triển mặc định không đăng ký phím tắt toàn cục)
bun run dev:macos --hotkeys    # khi cần phím tắt; thoát các phiên umuo khác trước
bun run verify                 # kiểm tra đầy đủ trước khi commit, giống CI
```

Các lệnh khác xem trong `package.json`. Mã nguồn nằm ở [`apps/macos/`](../../apps/macos/) (ứng dụng gốc), [`crates/`](../../crates/) (lõi Rust) và [`site/`](../../site/README.md) (trang web). Yêu cầu sản phẩm, kiến trúc và sổ tay phát hành có trong [tài liệu dự án](../README.md).

## Đóng góp

Chào đón Issue và Pull Request; quy trình xem [hướng dẫn đóng góp](../../CONTRIBUTING.md). Lỗ hổng bảo mật xin báo qua [kênh riêng tư](../../SECURITY.md).

## Giấy phép

[MIT](../../LICENSE), áp dụng cho toàn bộ kho mã (kể cả trang web `site/`). Tên “umuo” và biểu tượng rái cá không thuộc phạm vi giấy phép MIT: nếu phân phối bản đã sửa đổi, hãy dùng tên và biểu tượng khác. Mã của bên thứ ba được liệt kê trong [THIRD_PARTY_NOTICES](../../THIRD_PARTY_NOTICES).
