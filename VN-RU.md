# VRRemote cho Mac Apple Silicon

Bản làm việc cá nhân dựa trên RustDesk 1.5.5 (c8fcee54). Mã nguồn VRRemote nằm trong nhánh main. VPS hiện chạy RustDesk Server OSS riêng. Thay đổi ở đây áp dụng cho ứng dụng desktop. Không cần build lại máy chủ khi sửa giao diện.

## Dùng thử trên hai máy

1. Giải nén `build/VRRemote-1.5.5-macOS-arm64.zip` trên từng máy Mac Apple Silicon chạy macOS 12.3 trở lên. Mở VRRemote.app. Bản thử nghiệm được ký cục bộ. Nếu macOS chặn tệp tải từ mạng, dùng bản đã ký Developer ID và được Apple xác nhận khi phát hành.
2. Chờ cả hai máy hiển thị sẵn sàng. Máy nhận điều khiển cấp quyền ghi màn hình và trợ năng cho VRRemote khi cần. Khởi động lại ứng dụng nếu macOS yêu cầu.
3. Trên máy điều khiển, nhập ID của máy nhận và bấm Kết nối. Xác nhận tại máy nhận hoặc dùng mật khẩu tạm thời theo chế độ xác thực của máy đó. Chỉ chia sẻ thông tin phiên với người được phép.
4. Để kết thúc, ngắt kết nối ở máy bất kỳ. Nếu kết nối không thành công, kiểm tra cùng máy chủ và cùng khóa trước khi kiểm tra đường truyền.

## Build ở Mac hiện tại

Mở Terminal trong thư mục dự án và chạy một lệnh phù hợp.

| Lệnh | Khi dùng |
|---|---|
| `./build-vnru.sh` | Sau khi sửa Rust, thông số máy chủ hoặc muốn build cả Rust và Flutter |
| `./build-vnru.sh ui` | Sau khi chỉ sửa giao diện Flutter, dùng lại phần Rust đã build |
| `./build-vnru.sh check-vps` | Kiểm tra trực tiếp ID server và relay bằng cấu hình mặc định trên hồ sơ tạm |
| `./build-vnru.sh test` | Kiểm thử Flutter và kiểm tra bộ giá trị mặc định của riêng bản này |
| `open flutter/build/macos/Build/Products/Release/VRRemote.app` | Mở bản vừa build |

Hai lệnh build tự nén cả VRRemote.app bằng ditto và in SHA-256 của tệp ZIP trong thư mục build. Lần build tiếp theo cùng số phiên bản sẽ thay ZIP cũ sau khi kiểm tra thành công.

Đóng phiên thử hiện tại trước khi thay bản đang chạy. Bản Release dùng Rust 1.89.0, không bật LTO để rút ngắn vòng build. Bản chạy cục bộ ký ad hoc, không bật Hardened Runtime của bản phát hành. Chỉ dùng để thử trên máy của bạn. Không có chữ ký Developer ID và chưa notarize. Không có bước cài dịch vụ máy, thiết lập mật khẩu cố định hoặc cấp quyền tự động. Chỉ cấp quyền macOS phù hợp với vai trò máy và phiên được phép.

## Cấu hình kết nối

Sửa HOST, RELAY và PUBLIC_KEY trong `src/common/vn_ru.rs` rồi build đầy đủ. Khóa là nội dung id_ed25519.pub. Không sao chép khóa riêng từ máy chủ. Hệ thống giữ cách kết nối trực tiếp và dự phòng qua relay của RustDesk. Không ép chạy qua VPS cho mọi phiên.

Hồ sơ mới dùng ID server 103.245.236.153, relay 103.245.236.153:21117, để trống API Server. Máy đối tác cần cùng ID server và khóa công khai. Cài đặt đã lưu có ưu tiên cao hơn. VRRemote có mã gói com.vrremote.desktop và hồ sơ riêng. Lần đầu có thể có ID khác bản RustDesk cũ. Không cần xóa cấu hình cũ. Nếu có cấu hình cũ, kiểm tra Settings → Network và thay đồng thời ID Server, Relay Server, Key và API Server khi đổi máy chủ. Khi thử, hãy đóng ứng dụng RustDesk cũ để tránh nhầm ID giữa hai cửa sổ.

### Kiểm tra máy chủ sau khi thay đổi

Lệnh `./build-vnru.sh check-vps` dùng chương trình `examples/vrremote_vps.rs` liên kết với thư viện Rust của dự án. Bài kiểm tra xác nhận tên, địa chỉ và khóa trong hồ sơ tạm, thử NAT qua TCP 21115 và 21116, gửi yêu cầu đăng ký ban đầu qua UDP 21116, rồi ghép hai kết nối thử với cùng mã phiên ngẫu nhiên trên relay 21117. Chỉ gửi chuỗi kiểm thử. Không đăng ký khóa thiết bị và không mở quyền điều khiển máy.

Địa chỉ kiểm tra cố ý được cố định trong bài thử để tránh kết nối nhầm máy chủ. Khi chủ động đổi VPS, sửa địa chỉ tương ứng trong bài thử và cấu hình nguồn. WebRTC mặc định tắt trên hồ sơ này. Luồng thử không đo độ trễ giữa hai nước hay quyết định quyền ghi màn hình.

## Vị trí sửa mã

| Vị trí | Mục đích |
|---|---|
| src/common.rs và src/common/vn_ru.rs | Áp dụng cấu hình mạng mặc định vào đường khởi tạo desktop. Bỏ qua nếu đã cấu hình ID server khác |
| flutter/lib/desktop/pages/desktop_home_page.dart và flutter/lib/desktop/widgets/tabbar_widget.dart | Logo ở trang chính và tên trên thanh tab |
| res/mac-icon.png, flutter/assets/icon.png và flutter/macos/Runner/AppIcon.icns | Logo gốc 1024 px, ảnh trong ứng dụng và biểu tượng Finder, Dock |
| src/tray.rs | Hiển thị logo màu trên thanh menu |
| flutter/macos/Runner/Configs/AppInfo.xcconfig, Info.plist, Base.lproj/MainMenu.xib và Runner.xcodeproj | Tên gói, tệp thực thi, định danh, menu và scheme vrremote |
| flutter/lib/desktop/pages/connection_page.dart | Màn hình nhập ID |
| flutter/lib/common.dart | Màu và chủ đề giao diện |
| flutter/lib/common/widgets/dialog.dart | Hộp thoại và hành vi trường nhập |
| src/server/video_qos.rs và video_service.rs trong cùng thư mục | Điều chỉnh bitrate, FPS, lấy và nén khung hình |
| src/client.rs và src/rendezvous_mediator.rs | Kết nối và chọn phương thức truyền |

## Phụ thuộc và cách bảo trì

Giữ thư mục .tools trong bản làm việc hiện tại. Nó nằm ngoài Git, chứa Flutter 3.44.9, vcpkg ở 9e593bb18ea69cc5095e012465dcd675a822ed0d và bản lưu các tệp cầu nối. Dự án có Cargo.lock, flutter/pubspec.lock và flutter/macos/Podfile.lock. Không đưa cache hay khóa SSH vào Git.

Các thay đổi trong flutter/pubspec.yaml, pubspec.lock, common.dart, dialog.dart và connection_page.dart đến từ bản vá Flutter 3.44 trong .github/patches của dự án gốc. Bản vá khớp tên lớp chủ đề và tránh chọn lại chữ khi trường nhập lấy lại tiêu điểm. Cargo.toml, build.py, Podfile, Podfile.lock và Runner.xcodeproj/project.pbxproj đồng bộ nền tảng macOS 12.3 và CocoaPods. Podfile cũng nâng mức tối thiểu của các thư viện quá cũ để tương thích Xcode 27. SDK Flutter cục bộ có bản vá bộ lập lịch theo luồng CI macOS của dự án.

Cầu nối Rust–Dart lấy từ CI của rustdesk/rustdesk, artifact 17132462948 trên commit 79c881d0. Đã so sánh src/flutter_ffi.rs với tag 1.5.5. Khác biệt duy nhất trong tệp đó là xử lý nội bộ trên Windows, không thay đổi chữ ký hàm. Bản VRRemote lưu năm tệp cầu nối desktop trong Git để các máy CI có thể build độc lập. Script cục bộ có thể khôi phục từ .tools/bridge.zip sau khi kiểm tra SHA-256. Nếu thay chữ ký FFI hoặc nâng bản RustDesk cần dùng bộ cầu nối mới khớp với mã nguồn. Bản clone Git mới không tự có .tools.

Để đo phản hồi, thử hai máy đã được cấp phép, giữ độ phân giải và nội dung giống nhau khi so kết nối trực tiếp với relay. Độ trễ Mac tới VPS không phản ánh toàn bộ tuyến Việt Nam – Nga.
