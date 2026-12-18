<p align="center"><img src="flutter/assets/icon.png" width="96" alt="VRRemote"></p>

# VRRemote

[![Desktop CI](https://github.com/rupphi/VRRemote/actions/workflows/desktop.yml/badge.svg)](https://github.com/rupphi/VRRemote/actions/workflows/desktop.yml)

Ứng dụng điều khiển máy tính từ xa dựa trên [RustDesk 1.5.5](https://github.com/rustdesk/rustdesk/tree/c8fcee54fa301850cbe22190e0c2dc38ba4f67bf), dùng máy chủ ID và relay tự quản. Bản thử nghiệm dành cho các thiết bị mà bạn có quyền truy cập.

## [Tải phiên bản đã build](https://github.com/rupphi/VRRemote/releases)

| Nền tảng | Tệp | Cách chạy |
|---|---|---|
| Windows x64 | `VRRemote-Windows-x64.zip` | Giải nén tất cả, mở `VRRemote.exe` ngay trong thư mục chứa DLL và `data`. |
| macOS 12.3+ trên Apple Silicon | `VRRemote-macOS-arm64.zip` | Giải nén và mở `VRRemote.app`. |
| Linux x64, build trên Ubuntu 24.04 | `VRRemote-Linux-x64.tar.gz` | Giải nén và chạy `./VRRemote/VRRemote` trong phiên đồ họa. |

Mã kiểm tra của Windows và Linux nằm trong `SHA256SUMS.txt`. Bản Mac có tệp `.sha256` đi kèm. Trên Windows, có thể đối chiếu bằng PowerShell trước khi giải nén.

```powershell
Get-FileHash .\VRRemote-Windows-x64.zip -Algorithm SHA256
```

Bản Windows chưa ký Authenticode. Bản Mac dùng chữ ký ad hoc, chưa notarize. Hệ điều hành có thể cảnh báo hoặc chặn ứng dụng. Không tắt các tính năng bảo vệ hệ thống.

## Thử kết nối

1. Mở VRRemote trên hai máy. Với hồ sơ mới, ứng dụng đã có cấu hình máy chủ và khóa công khai. Nếu thiết bị đã lưu máy chủ khác, hãy kiểm tra phần Mạng theo [hướng dẫn cấu hình](VN-RU.md).
2. Chờ cả hai báo sẵn sàng. Nếu Mac là máy nhận điều khiển, cấp quyền ghi màn hình và trợ năng cho VRRemote khi được yêu cầu.
3. Nhập ID của máy nhận vào máy điều khiển rồi chọn Kết nối. Chấp nhận phiên ở máy nhận hoặc dùng mật khẩu tạm thời. Kết thúc phiên sau khi thử. Không đăng ID hay mật khẩu vào issue hoặc log công khai.

## Mã nguồn và CI/CD

```sh
git clone --recurse-submodules https://github.com/rupphi/VRRemote.git
cd VRRemote
```

[GitHub Actions](.github/workflows/desktop.yml) build song song Windows x64 và Linux x64 và kiểm tra tệp đã đóng gói. Push lên `main`, pull request và lần chạy thủ công tạo artifact để kiểm thử. Đẩy một tag phiên bản `v*` để xuất bản hai gói đã kiểm tra lên cùng một GitHub Release. Tag có dấu gạch ngang được đánh dấu thử nghiệm. Chọn một tag mới cho mỗi lần phát hành.

Ví dụ tạo bản thử nghiệm tiếp theo từ commit đã kiểm tra trên nhánh `main` của bạn.

```sh
git tag v1.5.5-vr.4
git push origin v1.5.5-vr.4
```

### Phát hành macOS từ Mac Apple Silicon

GitHub Actions không chạy máy macOS. Trên máy Mac đã chuẩn bị [môi trường build](VN-RU.md), dùng `./release-macos.sh <tag>` sau khi Windows và Linux đã phát hành. Script xác nhận commit của tag trùng với HEAD, build ứng dụng, chạy kiểm thử, kiểm tra gói đã giải nén rồi tải ZIP và mã SHA-256 lên cùng release. Script không ghi đè tệp macOS đã phát hành.

Cấu hình desktop ở [src/common/vn_ru.rs](src/common/vn_ru.rs). Chỉ đưa khóa công khai vào mã nguồn. [Quy trình build cục bộ trên Mac và kiểm tra VPS](VN-RU.md) mô tả các công cụ, hồ sơ thử và nguồn gốc tệp cầu nối Flutter 3.44. Các tệp cầu nối desktop đã có trong Git. Khi đổi chữ ký FFI, cần cập nhật các tệp tương ứng.

VRRemote là bản tùy chỉnh độc lập. Xem [giấy phép AGPL-3.0](LICENCE) và [tài liệu RustDesk gốc](README.upstream.md). Các workflow gốc được lưu để tham khảo ở `.github/upstream-workflows`.
