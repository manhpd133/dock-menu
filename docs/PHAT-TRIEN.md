# Ghi chú phát triển

Dành cho ai muốn sửa mã hoặc tự dựng app. Cần Xcode 26 trở lên.

- `./build.sh` dựng app vào `~/Library/Caches/ben-build`.
- `./build.sh install` dựng rồi cài vào `/Applications/Dock Studio.app`.
- Cấu hình nằm ở `~/Library/Application Support/Ben/config.json`.
- Nếu Dock macOS không trở lại, chạy `"/Applications/Dock Studio.app/Contents/MacOS/Ben" --restore-dock`.

Biến môi trường khi thử: `BEN_HOME` (cấu hình riêng), `BEN_DOCK_DOMAIN` (Dock giả), `BEN_HOUR` (giờ giả), `BEN_OPEN` (mở bảng), `BEN_SELFTEST=1`, `BEN_T` (mốc thời gian của cảnh), `BEN_AWAKE=1` (không cho cảnh nghỉ).

Dựng nhanh khi đang sửa: `FAST="-Onone -j8" ./build.sh`. Không cài và không đo tốc độ bằng bản này.

## Chụp, quay, ghi âm

⌃⌥S chụp một vùng, ⌃⌥R quay hoặc dừng quay, ⌃⌥M ghi âm hoặc dừng. Ảnh và phim nằm ở `~/Pictures/Dock Studio`, bản ghi âm ở `~/Music/Dock Studio`.

## Thú nuôi

Hình lấy từ [Fluent Emoji](https://github.com/microsoft/fluentui-emoji) của Microsoft (giấy phép MIT, bản gốc và giấy phép ở `Assets/fluent`). `tools/pets.py` tách từng hình thành đầu, thân, đuôi, chân và đổi màu lông, kết quả ở `Assets/pets`. Capybara và đuôi cáo vẽ thêm theo cùng nét. Khớp và tư thế ở `Sources/Critter.swift`, tính nết và bảng chăm sóc ở `Sources/Pets.swift`. Nuôi được tối đa ba con, ẩn hiện bằng menu chuột phải hoặc trong Cài đặt.

Trò chơi ở `Sources/Play.swift`: thêm một trò thì thêm vào `PlayKind`, cho đồ chơi chạy trong `stepGame`, cho thú phản ứng trong `act`, vẽ trong `ToyLayer`. Thú luôn đi trên mép dock (`Pets.ground`), giới hạn theo dock lúc không phóng to. `PetActor` là đối tượng dùng chung nên lớp vẽ phải nhận số khung hình (`PetSprite.frame`), nếu không SwiftUI bỏ qua và hình đứng khựng. `Pets.busy` giữ dock hiện tới khi chơi, ăn, vuốt ve xong; bấm sang cửa sổ khác thì `DockController.clickedAway` thôi giữ.

## Bài đang phát

`Sources/Player.swift` hỏi CoreAudio app nào đang phát ra tiếng (`audible`), rồi mới đọc tên bài: trình duyệt thì qua AppleScript (`tabScript`, chỉ giữ tab thuộc danh sách `sites`), VLC và QuickTime qua AppleScript, app khác tự khai là nhạc hoặc video thì lấy tên cửa sổ. Thêm một trang thì thêm vào `sites`. Nút dừng, chuyển bài trên trình duyệt gửi phím phát nhạc của bàn phím. Thử giao diện: `BEN_MEDIA=$'true\thttps://www.youtube.com/watch?v=…\tTên - YouTube'`; `BEN_MEDIA=nghe` để nghe thật khi có `BEN_MOUSE`.

## Menu của từng app

`Sources/AppMenu.swift` đọc thanh menu của app qua quyền Trợ năng, mục Mở gần đây được đưa ra đầu menu (`AppMenu.recents`), menu con khác chỉ đọc khi mở tới (`LazyMenu`), bấm bằng `AXPress` sau khi đưa app lên trước. `BEN_LOG=menu` in menu của mọi app đang chạy, không in tên cửa sổ. `BEN_MENU=<mã ô>` mở menu của một ô để xem hình, ví dụ `BEN_MENU=a:/Applications/Safari.app`; kèm `BEN_MOUSE=<mã ô>` để biểu tượng phồng lên.

"Hiện tất cả cửa sổ" gọi hàm nội bộ `CoreDockSendNotification` của macOS (`Expose`), không có hàm này thì chỉ đưa app lên trước. "Mở khi đăng nhập" đi qua System Events (`LoginItems`), chỉ xin quyền Automation khi bấm.

`BEN_SCREEN=1` đưa dock sang màn phụ đầu tiên (`AppDelegate.move`). `BEN_HOP=30` cho dock đổi màn 30 lần và in bộ nhớ. `BEN_RE=1` rê chuột giả qua cả dock trong 6 giây rồi in nhịp vẽ, khung trễ và độ giãn; chạy kèm `BEN_MOUSE=none`.

## Cửa sổ nằm giữa cảnh và thú

`Room.gap(.behind)` cho cửa sổ dừng cao hơn mép dock 12 điểm (ở cỡ biểu tượng 32, tỉ lệ theo cỡ), để mép dưới khuất sau phần chân cảnh. Cảnh và thú vẫn vẽ trên cửa sổ như các chế độ khác.

## Lửa, nước và khói

`Sources/Breath.swift`: `Puff` tính sẵn ảnh cụm khói và cụm lửa, `Pen.stream` thả hạt. `Breath.at` bốc thăm mỗi lượt 22 giây xem cầu Rồng phun lửa, phun nước hay nghỉ. Muốn xem ngay thì đặt `BEN_DRAGON=fire` hoặc `water`.

## Đổi chỗ app

`Sources/Slide.swift`: `Slip` là độ lệch tạm của một ô, `Lifted` là biểu tượng đang cầm. Bố cục nhảy ngay về chỗ mới, `DockController.glide` kéo độ lệch về 0 theo lò xo. `BEN_KEO=1` tự kéo một app sau 4 giây để xem.

## Thêm theme

Theme mới phải nằm trong đúng một nhóm của `ThemeGroup`, có bài tự kiểm tra cho việc này. Chữ dùng SF Pro, không đặt kiểu chữ riêng cho từng theme.

Khai báo trong `Sources/Catalog.swift`, vẽ nền tĩnh ở `Backdrop` trong `Sources/Scene.swift`, cảnh động ở `Pen` trong `Sources/Sights.swift`. Các mảnh hình (tàu, người, nhà, cây, thuyền) nằm trong `Art.swift`, `Art2.swift`, `Art3.swift`.

Mười theme thêm ngày 2026-12-30 (Hà Nội, Sài Gòn, Điện Biên Phủ, Huế, Đà Lạt, Cyberpunk, Đế chế, Thảo nguyên, Khủng long, Không gian): công trình ở `Cities.swift`, mảnh hình phong cách ở `Styles.swift`, cảnh và nền dock (`Backdrop.more`) ở `Sights2.swift`. Công trình vẽ theo ảnh thật trên Wikimedia Commons. Voi, hươu cao cổ, khủng long, tên lửa... là hình Fluent Emoji (MIT) ở `Assets/cast`, gọi bằng `beast` hoặc `Art.cast`, xoay sắc độ bằng `hue`.

Nhóm Lịch sử Việt Nam (bản 1.1): mảnh hình ở `History.swift`, `History2.swift`, `History3.swift`, cảnh và nền ở `Sights3.swift`. Người dựng bằng `Art.troop` (áo, quần, `Hat`, `Arm`), rồng bằng `Pen.dragon` theo các điểm của `Pen.coil`. `BEN_SU=1` kèm `--art-sheet` để xem các mảnh này.

Dùng `scoped`, đừng dùng `drawLayer`, trừ khi cần làm mờ: `drawLayer` mở thêm một lớp vẽ trên GPU cho từng mảnh hình.

Xem hình mà không cần mở dock (`Ben` là tệp chạy trong gói app):

- `Ben --swatches out.png` vẽ các ô chọn theme
- `Ben --scene-sheet out.png 71 caurong tau` vẽ cảnh ở giây 71
- `BEN_W=1000` kèm `--scene-sheet` để xem dock ngắn; `Ben --art-sheet out.png 3 x` vẽ mảnh hình của mười theme mới
- `Ben --art-sheet out.png 2` và `Ben --pet-sheet out.png 2` vẽ từng mảnh hình và các con thú
- `Ben --pet-panel out.png` vẽ bảng nuôi thú
- `Ben --promo`, `--promo-tile`, `--promo-pet` xuất dock, tiện ích, thú nền trong suốt để làm ảnh giới thiệu (cú pháp ở đầu `Sources/Promo.swift`, luôn kèm `BEN_HOME` tạm)

## Ký và quyền

`build.sh` ký bằng chứng chỉ tự ký `Dock Studio Signing` trong Keychain riêng ở `~/Library/Application Support/Dock Studio Signing` (gồm `signing.keychain-db` và tệp `password`, sao lưu cả hai), không có thì dùng Apple Development, nhờ vậy quyền Trợ năng, quay màn hình và micro không mất sau mỗi lần cài. Máy không có chứng chỉ thì ký tạm, khi đó phải cấp lại quyền sau mỗi lần cài.

Mọi bản phát hành từ 1.5 phải ký bằng đúng `Dock Studio Signing`. Đổi hay mất chứng chỉ thì bản đang dùng của mọi người sẽ từ chối bản mới, họ phải tải tay và cấp lại quyền. Không đưa thư mục đó lên kho.

Mission Control chạy trong tiến trình Dock của macOS nên không tắt hẳn Dock cũ được. Dock Studio thu nó còn cỡ 1 và tự hiện lên che khi Mission Control mở (`SystemDock.barShowing`).

Tệp chạy tên `Ben`, thư mục cài đặt là `~/Library/Application Support/Ben`. Kiểm tra số thông báo: `open -n "/Applications/Dock Studio.app" --args --badges /tmp/so.txt`.

## Tiện ích

Cài đặt, mục Tiện ích: kéo thẻ xuống dock để thêm, kéo trên dock để đổi chỗ, kéo ra ngoài để bỏ. Cỡ từ 1×1 tới 4×1, lưu theo từng không gian (`Workspace.spans`). Cách bày từng cỡ ở `Sources/Tiles.swift`, kéo thả và bảng chọn ở `Sources/Arrange.swift`. Xem mọi cỡ: `Ben --tile-sheet out.png caurong`.

## Ẩn hiện và kiểm tra
- Dock bị giữ hiện khi: đang mở bảng, trình đơn, kéo thả, Mission Control, màn chào, hoặc Cài đặt đang ở phía trước tại mục Giao diện hay Tiện ích. Các mục Cài đặt khác không giữ dock.
- Tiến trình canh trả Dock macOS nếu app bị tắt đột ngột. `dock-chu.txt` ghi app nào đang nhận việc, `dock.lock` để hai bên không sửa Dock cùng lúc.
- `BEN_SELFTEST=1` chạy 86 bài tự kiểm tra, `BEN_SELFTEST=thu` chạy 32 bài về thú; chạy cùng lúc được (in `OK`/`HONG`, xong in `HET`). `BEN_SOAK=1` đổi dồn theme, cỡ, không gian và in bộ nhớ. `BEN_FPS=1` in nhịp vẽ, CPU, khung trễ. Luôn chạy kèm `BEN_HOME` tạm và `BEN_MOUSE=none`.

## Ghi âm, chụp, quay
- `Sources/Audio.swift`: danh sách thiết bị, bộ ghi (micro qua AVCapture, tiếng máy qua ScreenCaptureKit, cả hai thì trộn), nối với app Ghi âm. "Đầu ra" ghi tiếng đang phát và đổi luôn loa của macOS.
- Tiếng máy, chụp và quay cần quyền Ghi màn hình. Bật quyền xong app tự mở lại (`--can-capture` để hỏi, `--panel capture` để mở lại bảng, `--relaunch-test` để thử).
- Chỉ ghi micro thì để Voice Memos tự ghi và tự lưu, qua phím tắt "Dock Studio Ghi âm" (`tools/shortcut.py`, ký lúc chạy): có đầu vào thì bắt đầu, không có thì dừng. Có tiếng máy thì Dock Studio tự ghi vào thư mục Nhạc. Lệnh nhập tệp `RCImportRecording` là lệnh nội bộ, Shortcuts không cho thêm. Gọi phím tắt bằng mã định danh vì tên bị lưu dạng dấu tách rời. `BEN_MEMOS=1` để thử khi có BEN_HOME. Không ghi thẳng vào thư mục dữ liệu của app đó.
- Thử: `BEN_SNDTEST=mic|may|mic+may|mic=<tên>`, `BEN_RECTEST=may+mic`, `BEN_SHOTRECT=x,y,w,h`, `BEN_NOACCESS=1` xem màn xin quyền. Chạy từ dòng lệnh sẽ mượn quyền của Terminal/Claude; muốn thử đúng quyền của app thì dùng `open -n --env`.

## Nhảy khi có thông báo

`Sources/Bell.swift`. App đọc số trên Dock macOS mỗi 1,5 giây (`Apps.took`); số tăng thì `DockController.ring` cho biểu tượng nhảy 5 nhịp. Dock đang ẩn hoặc bị app toàn màn hình che thì mở một cửa sổ nhỏ (`BellPanel`) ở mép dưới, chuyển động do Core Animation chạy. Không nhảy: app đang ở phía trước, app vừa mở dưới 15 giây, 10 giây đầu sau khi Dock macOS khởi động lại, app không có trên dock. App chỉ gửi banner mà không gắn số thì không nhận ra được. Thử: `BEN_RING=<đường dẫn app>`; xem vì sao nhảy hay không: `BEN_LOG=1`.

## Chừa chỗ cho dock

`Sources/Room.swift`. macOS chỉ chừa chỗ cho Dock của chính nó. Ở chế độ Luôn hiện, cửa sổ chạm đáy được co chiều cao qua Trợ năng cho vừa phía trên dock; cửa sổ kéo quá đáy hoặc chưa chạm đáy thì để yên; đổi chế độ thì trả lại chiều cao cũ. Khoảng cách tính từ độ cao cảnh của từng theme (`Room.skyline`, thêm theme có cảnh thì thêm số ở đây) và chiều cao của thú. Thử trên một cửa sổ riêng: `BEN_ROOM_PID=<pid>`, mở bằng `open -n --env` để có quyền.

## Tự cập nhật

`Sources/Update.swift` hỏi bản phát hành mới nhất trên GitHub, tải tệp zip, kiểm chữ ký theo đúng chứng chỉ của bản đang chạy rồi thay app. Bản tự dựng chỉ báo có bản mới, không tự cài. Thử với nguồn giả: `BEN_FEED`, `BEN_UPDATE=xem|cai`, `BEN_IDLE`.

## Bộ nhớ

Biểu tượng vẽ ở cỡ vừa đủ cho lúc phồng to nhất (`Apps.side`), dạng BGRA sRGB để CoreAnimation không chép thêm bản chuyển màu. Đổi theme, cỡ hay màn hình thì `purgeSoon` bỏ ảnh vẽ sẵn cũ. Đo bằng `vmmap -summary <pid>`, dòng Physical footprint. Khi thử chế độ Luôn hiện, đặt `"room" : "none"` trong cấu hình thử, nếu không bản thử sẽ co cửa sổ thật.

## Máy đời cũ

`Sources/Compat.swift`. `build.sh` dựng hai loại chip song song rồi ghép bằng `lipo`: chip Apple từ macOS 14, chip Intel từ macOS 12.3 với cờ `OLDOS`. `ARCHS=arm64` để dựng một loại.

- Observation của Apple chỉ có từ macOS 14. Phần `OLDOS` dùng bộ thay thế trong `Observe.swift`; `OldViews.swift` thay Form, Section, Toggle, Picker, NavigationSplitView. Vì vậy mọi khung nhìn viết `struct X: Seen { var seen: some View }`, không viết `View`/`body`.
- Không xuống được macOS 11 trở về trước: `Canvas` và `TimelineView`, là thứ vẽ mọi cảnh, chỉ có từ macOS 12.
- macOS 12 tô ảnh bằng CPU, nét có hàng nghìn mảnh rất chậm, nên `Backdrop.shot` chia nền thành từng đoạn. `--backdrops` in thời gian vẽ nền của mọi giao diện.
- Biểu tượng hệ thống mới hơn macOS 12 đi qua `sign(_:_:)`.

- API mới hơn macOS 14 phải có đường lùi: kính (`View.glass`), quay phim (`Reel`: `NewReel` từ macOS 15, `OldReel` cho 14), âm lịch (`Lunar.swift`, vì lịch Việt của Apple chỉ có từ macOS 26), quyền đọc bảng nhớ tạm.
- `Pace` hạ nhịp vẽ xuống 30 khi máy Intel trễ quá một phần tư số khung.
- Thử trên máy mới: `BEN_OLD=1` giả làm macOS 14, `BEN_INTEL=1` giả làm máy Intel, `arch -x86_64 .../Ben` chạy phần Intel qua Rosetta. Không thay được máy thật.

## App bị kẹt

`Sources/Pulse.swift`. Một luồng riêng gõ vào vòng lặp chính mỗi giây. Kẹt 6 giây thì ghi `~/Library/Logs/Dock Studio/ket-*.txt` (bước đang làm, máy, macOS, màn hình, mẫu của `sample`); kẹt 45 giây thì trả Dock macOS, thoát và mở lại một lần ở chế độ nhẹ. Thử bằng `BEN_HANG=60 BEN_HANG_LIMIT=12`; `BEN_MODAL=1` để chắc rằng hộp thoại mở lâu không bị tính là kẹt. Gõ vào vòng lặp chứ không vào `DispatchQueue.main`, vì hàng đợi chính đứng im khi menu mở từ trong nó.

## Hạn mức AI

`Sources/Quota.swift`. Codex: `codex app-server`, gọi `account/rateLimits/read`. Claude: `claude -p /usage --output-format json`, đọc các dòng "Current session" và "Current week"; đây là chữ cho người đọc nên có thể đổi theo bản Claude Code. Không đọc file đăng nhập hay Keychain. Hỏi mười phút một lần khi thẻ ở trên dock. Chỉ có một dịch vụ thì thẻ hiện phiên 5 giờ và tuần, có cả hai thì mỗi bên một số (`QuotaItem.list`). `BEN_QUOTA=1` dùng số mẫu, `BEN_QUOTA=claude` là máy không có Codex.

Nhắc sắp hết: `Sources/Nhac.swift`. `Nhac.step` so số mới với `Config.quotaMarks` để mỗi mốc nhắc một lần, `Nhacker` giữ hàng chờ, `NhacPanel` là cửa sổ. Xem thử: `BEN_NHAC=20|5|ve|tuan|bam`.
