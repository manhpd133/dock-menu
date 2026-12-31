![Dock Studio, miễn phí cho máy Mac](docs/bia.png)

# Dock Studio

Thay dock mặc định của macOS bằng một dock có phong cảnh, tiện ích và cả thú nuôi. Hoàn toàn miễn phí.

Bản này phát triển tiếp từ [Dock Studio của kiichingo](https://github.com/kiichingo/dock-studio).

**[Tải Dock Studio](https://github.com/manhpd133/dock-menu/releases/latest)** · Mac chip Apple từ macOS 14 · Mac chip Intel từ macOS 12.3 · [Có gì mới](CHANGELOG.md)

![Mười giao diện lịch sử Việt Nam](docs/09-lich-su.png)

![Dock Studio đang chạy với năm giao diện](docs/dock-studio.gif)

| | | |
|---|---|---|
| ![Kéo thả](docs/06-keo-tha.png) | ![Thành phố](docs/02-thanh-pho.png) | ![Nhập vai](docs/03-nhap-vai.png) |
| ![Các bộ khác](docs/04-chat-viet.png) | ![Tiện ích](docs/05-tien-ich.png) | ![Thú nuôi](docs/07-thu-nuoi.png) |

## Có gì trong app

- **44 giao diện.** Mười trang sử Việt từ Lạc Long Quân, trống đồng, Âu Lạc, Bạch Đằng tới Chăm Pa và triều Nguyễn. Rồi Hà Nội, Sài Gòn, Điện Biên Phủ, Huế, Đà Lạt, Cầu Rồng, Tết, sơn mài, gạch bông, Cyberpunk, Đế chế, khủng long, không gian, và các bản kính tối giản.
- **11 tiện ích trên dock.** Bài đang phát từ Spotify, Apple Music, YouTube, SoundCloud và các trình phát khác, lịch kèm âm lịch, đồng hồ, thời tiết, tình trạng máy, hẹn giờ tập trung, bảng nhớ tạm, ghi âm, chụp và quay màn hình, hạn mức Claude và Codex, thú nuôi.
- **Menu theo từng app.** Bấm chuột phải là có lệnh của chính app đó: cửa sổ mới, tab mới, mở gần đây và cả thanh menu.
- **8 bạn thú.** Nuôi được ba con một lúc, sáu trò để chơi cùng.
- Kéo thả để thêm, đổi chỗ, bỏ app và tiện ích, các biểu tượng trượt nhường chỗ cho nhau. Dock luôn hiện, tự ẩn, hoặc né cửa sổ. Cửa sổ nằm được giữa phong cảnh và thú.

## Cài đặt

1. Tải tệp `.zip` ở [trang tải](https://github.com/manhpd133/dock-menu/releases/latest), mở ra, kéo **Dock Studio** vào thư mục Applications.
2. Mở app. Lần đầu macOS sẽ chặn vì app chưa được Apple xác nhận (chưa notarize).
3. Vào **System Settings > Privacy & Security**, kéo xuống dưới, bấm **Open Anyway** cạnh dòng Dock Studio.

Chỉ làm bước 3 nếu bạn tải từ đúng trang này. Muốn chắc hơn thì so mã SHA-256 ghi trong trang tải, hoặc đọc mã nguồn rồi tự dựng.

## Quyền app xin

Quyền nào không cấp thì chỉ tính năng đó không chạy.

| Quyền | Dùng để |
|---|---|
| Accessibility | Hiện số thông báo, cho biểu tượng nhảy khi có thông báo mới, đọc menu của app khi bạn bấm chuột phải, co cửa sổ lại để không nằm dưới dock, và bấm dừng, chuyển bài trên trình duyệt |
| Screen Recording | Chụp, quay màn hình, ghi tiếng của máy |
| Microphone | Ghi âm, quay video kèm tiếng |
| Calendar | Hiện sự kiện kế tiếp |
| Automation | Điều khiển Spotify, Apple Music, VLC, QuickTime, đọc tên bài từ tab nhạc và video trong trình duyệt, dọn Thùng rác, đặt app mở khi đăng nhập |

## Dữ liệu của bạn

App không có tài khoản, không quảng cáo, không thu thập dữ liệu sử dụng. Bảng nhớ tạm chỉ nằm trong bộ nhớ và mất khi tắt app. App dùng mạng cho bốn việc:

- Thời tiết: gửi toạ độ thành phố bạn chọn, hoặc tên thành phố bạn tìm, tới [Open-Meteo](https://open-meteo.com).
- Nhạc: tải ảnh bìa. Bài phát trên YouTube, SoundCloud thì hỏi đúng trang đó tên kênh và ảnh bìa. Khi tìm lời thì gửi tên bài, ca sĩ, album tới [LRCLIB](https://lrclib.net). Địa chỉ các tab khác không được lưu hay gửi đi đâu.
- Hạn mức AI: chỉ khi thẻ này đang ở trên dock hoặc bảng của nó đang mở. Dock Studio chạy công cụ `claude` và `codex` có sẵn trên máy rồi đọc số phần trăm chúng trả về. App không đọc mật khẩu hay mã đăng nhập của bạn; việc gọi mạng do hai công cụ đó làm.
- Cập nhật: hỏi GitHub xem có bản mới không và tải bản mới về. Không gửi gì về bạn hay máy của bạn. Tắt được trong Cài đặt, mục Chung.

## Gỡ app

Dock Studio chỉ đổi Dock của macOS khi bạn bật mục thay Dock. Khi thoát, app trả Dock về như cũ.

1. Thoát Dock Studio từ biểu tượng trên thanh menu.
2. Kéo app từ Applications vào Thùng rác.

Nếu Dock của macOS vẫn nhỏ xíu hoặc bị ẩn, mở lại app rồi thoát, hoặc chạy lệnh này trước khi xoá:

```bash
"/Applications/Dock Studio.app/Contents/MacOS/Ben" --restore-dock
```

Đã lỡ xoá app thì các lệnh dưới đưa cỡ và chế độ ẩn của Dock về mặc định của macOS:

```bash
defaults delete com.apple.dock tilesize
defaults delete com.apple.dock autohide
defaults delete com.apple.dock autohide-delay
killall Dock
```

## Tự dựng

Cần Xcode. Chạy `./build.sh`, hoặc `./build.sh install` để dựng rồi cài. Chi tiết ở [docs/PHAT-TRIEN.md](docs/PHAT-TRIEN.md).

## Nguồn hình

Thú nuôi và một số nhân vật dùng [Fluent Emoji](https://github.com/microsoft/fluentui-emoji) của Microsoft, giấy phép MIT ([bản gốc](Assets/fluent/LICENSE.txt)). Phần còn lại vẽ riêng cho app.

Dock Studio là dự án cá nhân, không liên quan tới Apple hay các thương hiệu có biểu tượng xuất hiện trong ảnh.
