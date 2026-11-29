# Sơ đồ chỗ ngồi Concert tương tác (Interactive Concert Seat Map)

> Bài thi Giữa kỳ — Học phần **Phát triển phần mềm cho thiết bị di động**

---

## 1. Mô tả đề tài

Ứng dụng di động xây dựng bằng **Flutter / Dart (Material 3)** cho nền tảng Android, thuộc **Đề tài 1: Sơ đồ chỗ ngồi Concert/Sân vận động**. Màn hình chính hiển thị sơ đồ không gian tương tác gồm **200 vị trí chỗ ngồi** chia theo 3 phân khu **Standing**, **VIP** và **Standard** uốn theo đường cong khán đài hướng về cụm kiến trúc sân khấu (`SÂN KHẤU`, `CATWALK`, `B-STAGE`, `FOH`), có lối đi phân cách, ký hiệu hàng ghế (`H1..H5`) và nhãn phân khu rõ ràng trên nền tối matte concert (`#0D0D0F`).

Toàn bộ sơ đồ chính (cụm sân khấu, lối đi, mặt sàn phân khu, nhãn khu/nhãn hàng, 200 ghế, vòng sáng định vị spotlight và đường ngắm sightline) được tự vẽ trọn vẹn trên **một bề mặt `CustomPaint` / `SeatMapPainter` duy nhất** — tuyệt đối không tạo 200 `Button`/`Widget` riêng lẻ cho từng ghế và không sử dụng `InteractiveViewer`. Widget `SeatMapMinimap` ở góc dưới trái chỉ đóng vai trò tiện ích điều hướng thu nhỏ độc lập khi người dùng phóng to trên `1.35×`.

### Trạng thái trực quan của đối tượng (04 trạng thái)

| Trạng thái | Màu sắc & Hình dạng | Viền & Biểu tượng vẽ Canvas | Tương tác |
| :--- | :--- | :--- | :--- |
| **Trống** (`available`) | Tô nền màu phân khu lì (`Standing` tròn `#7E7CE0`, `VIP` chữ nhật bo góc có tựa lưng `#DF7A33`, `Standard` vuông bo góc `#3FA8A8`) | Không viền sáng, hiển thị sạch | Chạm để chọn (khi khớp bộ lọc hiện tại) |
| **Đang chọn** (`selected`) | Nền vàng champagne `#F4D078` | Viền trắng `1.8px` + dấu kiểm `✓` tối ở tâm | Chạm lần nữa trên Canvas, bấm xóa hoặc bấm **Đặt vé mẫu** trong Bottom Sheet |
| **Đã đặt** (`booked`) | Nền xám than chì `#222228` | Đường gạch chéo `/` màu xám `#52525B` | Không thể đặt; chạm để xem chi tiết qua `SnackBar` nổi & Bottom Sheet |
| **Đang khóa** (`locked`) | Nền đỏ burgundy `#4A181D` | Viền đỏ sẫm `#7F1D1D` + dấu nhân `X` màu `#F87171` | Không thể đặt; chạm để xem chi tiết qua `SnackBar` nổi & Bottom Sheet |

- **Khi áp dụng bộ lọc/tìm kiếm:** Ghế không khớp điều kiện được làm mờ xuống độ trong suốt `alpha = 0.15` và không nhận chọn mới; ghế **đang được chọn** nhưng không khớp bộ lọc hiện tại vẫn được giữ nguyên trong danh sách vé với `alpha = 0.45` kèm đường viền nét đứt vàng champagne và cho phép chạm để bỏ chọn.
- **Vòng đời đặt vé giả lập:** Người dùng có thể bấm nút **Đặt vé mẫu** trong Bottom Sheet mở rộng để xác nhận chuyển các ghế đang chọn từ `Đang chọn → Đã đặt` ngay trong phiên sử dụng.
- **Phạm vi dữ liệu:** Sử dụng 100% dữ liệu giả lập tất định cục bộ (`ConcertMockData`), không gọi API, không dùng cơ sở dữ liệu và không thêm bất kỳ package bên thứ ba nào ngoài Flutter SDK.

---

## 2. Hướng dẫn chạy và kiểm thử

### Yêu cầu môi trường
- **Flutter SDK:** `>= 3.47.x` (đã kiểm chứng trên Flutter `3.50.1` stable)
- **Dart SDK:** `^3.13.7` (tương thích Dart `3.14.0`)
- **Android Toolchain:** Android SDK, JDK 17 tương thích Gradle của dự án, thiết bị Android thật (bật USB Debugging) hoặc Android Emulator (ví dụ `Pixel_7`).

### Các lệnh biên dịch và chạy ứng dụng

Chạy tại thư mục gốc của dự án:

```sh
# 1. Tải cấu hình phụ thuộc từ Flutter SDK
flutter pub get

# 2. Kiểm tra danh sách máy ảo Android và khởi động máy ảo (nếu chưa cắm điện thoại thật)
flutter emulators
flutter emulators --launch Pixel_7

# 3. Kiểm tra thiết bị Android đã sẵn sàng (ví dụ emulator-5554) rồi chạy ứng dụng
flutter devices
flutter run -d emulator-5554

# 4. Kiểm tra phân tích mã tĩnh (0 cảnh báo / lỗi)
flutter analyze

# 5. Chạy toàn bộ bộ kiểm thử đơn vị và kiểm thử giao diện
flutter test

# 6. Biên dịch gói cài đặt APK Debug
flutter build apk --debug
```

File cài đặt sau khi build nằm tại `build/app/outputs/flutter-apk/app-debug.apk` (thư mục `build/` đã được cấu hình loại trừ trong `.gitignore`).

### Tổ chức bộ kiểm thử tự động (`test/`)

| Thư mục / Tệp | Nội dung xác minh |
| :--- | :--- |
| `test/data/` | Đúng 200 ghế, mã ghế duy nhất, phân bổ giá/hình dạng theo khu, tỷ lệ trạng thái cố định `124/52/24`, đường cong khán đài không chồng lấn sân khấu hay lối đi |
| `test/engine/` | Biến đổi khứ hồi `Screen ↔ World`, giữ cố định điểm dưới tâm zoom 2 ngón, kẹp biên bất đối xứng, hit-testing phân cấp theo khu và khớp chính xác cung bo tròn `RRect` / hình tròn |
| `test/state/` | Vòng đời `CameraController` & `ConcertMapController`, bảo toàn thứ tự chọn, đặt vé mẫu, tính tổng tiền VND, bộ lọc đa tiêu chí, snapshot bất biến |
| `test/ui/` | Gesture kéo/pinch đa điểm, quán tính trượt Fling, đồng bộ hai chiều Bottom Sheet, danh sách cuộn dài, spotlight & sightline, Minimap, thẻ Legend nổi không chặn bản đồ, Reset View, xoay màn hình, `RestorationMixin`, `Semantics` & cỡ chữ `2.0x` |
| `test/widget_test.dart` | Kiểm thử khởi chạy toàn ứng dụng |

---

## 3. Kiến trúc mã nguồn

Dự án tách biệt nghiêm ngặt giữa **Dữ liệu (`data`)**, **Toán học tọa độ (`engine`)**, **Trạng thái ứng dụng (`state`)** và **Lớp hiển thị Canvas / Giao diện (`ui`)**:

```text
lib/
├── main.dart                              # Điểm vào ứng dụng, cấu hình Material 3 Dark Theme & RestorationScope
├── data/                                  # Tầng dữ liệu bất biến (độc lập hoàn toàn với UI)
│   ├── seat.dart                          # Model WorldRect, Seat, các enum SeatZone/SeatStatus/SeatShape
│   ├── zone_section.dart                  # Thông tin cấu trúc lưới của từng phân khu
│   └── concert_mock_data.dart             # Dữ liệu giả lập tất định: 200 ghế theo cung khán đài, sân khấu, 6 lối đi
├── engine/                                # Tầng toán học Dart thuần (không phụ thuộc Flutter UI)
│   ├── camera_transform.dart              # Phép biến đổi bất biến (scale, tx, ty), pan & focal zoom
│   ├── coordinate_transformer.dart        # Chuyển đổi hai chiều World ↔ Screen & khung nhìn khả kiến
│   ├── viewport_clamper.dart              # Tính fitScale, giới hạn zoom và kẹp biên dịch chuyển bất đối xứng
│   └── hit_tester.dart                    # Hit-testing phân cấp theo phân khu, khớp chính xác hình tròn & góc bo RRect
├── state/                                 # Tầng quản lý trạng thái tập trung (Single Source of Truth)
│   ├── camera_controller.dart             # ValueNotifier<CameraTransform>, xử lý chuỗi gesture & mục tiêu focus
│   ├── framed_viewport.dart               # Khung nhìn xét vùng trống giữa thanh HUD và Bottom Sheet
│   ├── concert_map_controller.dart        # Quản lý ghế chọn, đặt vé mẫu, ghế đang xem, focus, lọc & lưu trạng thái
│   ├── filter_state.dart                  # Logic kết hợp lọc Khu vực + Trạng thái + Từ khóa mã ghế
│   └── seat_map_render_state.dart         # Snapshot bất biến truyền sang lớp vẽ Canvas
└── ui/                                    # Tầng giao diện và vẽ Canvas
    ├── concert_palette.dart               # Bảng màu hiển thị thống nhất cho Canvas, Legend và Sheet
    ├── canvas/
    │   ├── seat_map_paint_cache.dart      # Khởi tạo sẵn ui.Picture nền tĩnh, Paint, Path, RRect, Shader & TextPainter
    │   ├── seat_map_painter.dart          # CustomPainter duy nhất vẽ toàn bộ sơ đồ 200 ghế & xuất node Semantics
    │   ├── interactive_seat_canvas.dart   # Tiếp nhận gesture Pan/Fling/Pinch/Tap và gắn RepaintBoundary
    │   └── seat_map_minimap.dart          # Tiện ích bản đồ thu nhỏ tra cứu O(k) hỗ trợ điều hướng khi phóng to
    ├── widgets/
    │   ├── filter_search_bar.dart         # Thanh tìm kiếm mã ghế, bộ lọc khu/trạng thái, đếm kết quả
    │   ├── legend_panel.dart              # Thẻ chú thích nổi (floating card) không chặn tương tác bản đồ
    │   ├── camera_zoom_controls.dart      # Cụm nút hỗ trợ +/- và nhãn hiển thị hệ số phóng đại
    │   └── seat_bottom_sheet.dart         # Expandable Bottom Sheet đồng bộ hai chiều & xác nhận đặt vé mẫu
    └── screens/
        └── concert_map_screen.dart        # Màn hình chính điều phối bố cục dọc/ngang, Fling và RestorationMixin
```

---

## 4. Tổ chức dữ liệu và bố cục sơ đồ

- **Không gian bản đồ (World Space):** Kích thước cố định `1600 × 1200` đơn vị thế giới.
- **Cụm sân khấu, độ cong khán đài và lối đi:** `MAIN STAGE` đặt ở phía trên trung tâm `(400, 70, 800, 140)` nối liền đường dẫn `CATWALK`, mở rộng thành `B-STAGE` ở trung tâm khu Standing và bàn điều khiển `FOH` `(745, 782, 110, 36)`. Các dãy ghế và bậc sàn uốn nhẹ theo hàm parabol `stadiumArcOffset(x)` hướng hai cánh về tâm sân khấu, kèm chỉ dẫn hàng `H1..H5` dọc mép phân khu. Sáu dải lối đi (`aisles`) tách rời rõ các phân khu và không giao cắt với bất kỳ ghế nào.
- **Phân bố 200 đối tượng theo 8 phân khu:**

| Phân khu | Các Block (Hàng × Cột) | Số lượng | Hình dạng & Màu hiển thị | Giá vé giả lập |
| :--- | :--- | ---: | :--- | ---: |
| **Standing** | `ST-L` (`4×5`), `ST-R` (`4×5`) | 40 | Hình tròn (`36×36`) — Tím Periwinkle `#7E7CE0` | `1.800.000 đ` |
| **VIP** | `VP-L` (`3×5`), `VP-C` (`3×10`), `VP-R` (`3×5`) | 60 | Chữ nhật bo góc `R=7` có tựa lưng — Cam đất `#DF7A33` | `3.500.000 đ` |
| **Standard** | `SD-L` (`5×6`), `SD-C` (`5×8`), `SD-R` (`5×6`) | 100 | Vuông bo góc `R=5` — Xanh Teal `#3FA8A8` | `1.200.000 đ` |
| **Tổng cộng** | **08 phân khu (`L / C / R`)** | **200** | | |

- **Mã định danh & Trạng thái ban đầu:** Ghế được đánh mã theo từng block từ trái sang phải, từ trên xuống dưới (`ST-L01..20`, `VP-C01..30`, `SD-R01..30`...). Với chỉ số toàn cục `i` (`0..199`), giá trị hoán vị `bucket = (i * 37 + 11) % 100` tạo đúng **124 ghế Trống / 52 ghế Đã đặt / 24 ghế Đang khóa**. Trạng thái gốc trong `Seat` là bất biến; ghế đang chọn và ghế đặt mẫu được quản lý độc lập tại tầng `state`.

---

## 5. Công thức chuyển đổi tọa độ và điều khiển Camera

Gọi $s$ là hệ số thu phóng (`scale`), $(t_x, t_y)$ là độ dịch chuyển (`translation`, đơn vị pixel cục bộ của Canvas), $(x_w, y_w)$ là tọa độ bản đồ (**World Coordinates**) và $(x_s, y_s)$ là tọa độ màn hình trên Canvas (**Screen Coordinates**):

### 5.1. Phép biến đổi hai chiều `World ↔ Screen`
- **World → Screen** (khớp chính xác với thứ tự `canvas.translate(tx, ty)` rồi `canvas.scale(s)` trong `SeatMapPainter`):
  $$x_s = x_w \cdot s + t_x, \qquad y_s = y_w \cdot s + t_y$$
- **Screen → World** (dùng cho Hit-testing và Viewport Culling):
  $$x_w = \frac{x_s - t_x}{s}, \qquad y_w = \frac{y_s - t_y}{s}$$

### 5.2. Tỷ lệ mặc định (`fitScale`) và giới hạn thu phóng
Với kích thước vùng vẽ $(W, H)$ và khoảng chừa giao diện trên/dưới/phải $(T, B, R)$ trong `FramedViewport`:
$$s_{\text{fit}} = \min\left(\frac{W - R}{1600},\; \frac{H - T - B}{1200}\right), \qquad s_{\min} = 0.9 \cdot s_{\text{fit}}, \qquad s_{\max} = 4.5 \cdot s_{\text{fit}}$$

Ở mức mặc định `fit()`, tâm thế giới $(800, 600)$ được đặt tại tâm vùng hiển thị không bị che khuất $\left(\frac{W - R}{2},\; T + \frac{H - T - B}{2}\right)$.

### 5.3. Pinch-to-Zoom quanh tâm hai ngón tay & Quán tính trượt (Pan Fling)
Trong `GestureDetector.onScaleUpdate`, hệ số phóng tích lũy của Flutter được quy đổi sang tỷ lệ gia tăng từng khung hình $d = \text{scale}_{\text{hiện tại}} / \text{scale}_{\text{trước}}$. Khi tâm hai ngón di chuyển một lượng $\Delta f$ tới $(f_x, f_y)$:

$$s_{\text{new}} = \text{clamp}(s_{\text{old}} \cdot d,\; s_{\min},\; s_{\max}), \qquad r = \frac{s_{\text{new}}}{s_{\text{old}}}$$

$$t_x' = f_x - (f_x - (t_x + \Delta f_x)) \cdot r, \qquad t_y' = f_y - (f_y - (t_y + \Delta f_y)) \cdot r$$

Khi kết thúc thao tác vuốt 1 ngón với vận tốc `>= 350 px/s`, màn hình chạy hiệu ứng trượt giảm tốc mượt (`450ms`, `Curves.easeOutCubic`) và tự động dừng ngay lập tức khi người dùng chạm tay lại vào màn hình.

### 5.4. Giới hạn phạm vi dịch chuyển bất đối xứng (Boundary Clamping)
Sau mọi bước Pan, Fling, Zoom hoặc xoay màn hình, `ViewportClamper.clamp()` kẹp độ dịch chuyển trên từng trục có chiều dài thế giới $L$, gốc $a$, kích thước khung nhìn $V$ và khoảng chừa hai đầu $(p_{\text{start}}, p_{\text{end}})$:
- Nếu $L \cdot s + p_{\text{start}} + p_{\text{end}} \le V$: căn giữa $t = \frac{V - L \cdot s}{2} - a \cdot s$.
- Ngược lại: $t = \text{clamp}\big(t,\; V - (a + L) \cdot s - p_{\text{end}},\; -a \cdot s + p_{\text{start}}\big)$.

`FramedViewport` sử dụng `edgePaddingX = 0.5W`, `edgePaddingTop = 0.45H`, `edgePaddingY = 0.65H`, cho phép kéo các hàng ghế `Standard` dưới cùng lên trên Bottom Sheet mở rộng mà không bao giờ làm sơ đồ tuột khỏi màn hình hay khuất dưới HUD / Bottom Sheet.

---

## 6. Phương pháp Hit-testing

1. **Tách biệt thao tác Kéo/Zoom và Chạm chọn:** `InteractiveSeatCanvas` sử dụng một `GestureDetector` duy nhất kết hợp `onScale*` và `onTapUp` (cờ `_gestureConsumed` chặn chọn nhầm sau khi kéo/zoom).
2. **Đổi tọa độ & Phân cấp không gian 2 tầng (Section Bounding-Box Pruning):** Tọa độ cục bộ `details.localPosition` được biến đổi ngược `Screen → World`. `HitTester.hitTest` kiểm tra nhanh 8 khung `ZoneSection.bounds` trước rồi mới xét các ghế bên trong phân khu trúng đích, giảm số phép kiểm tra từ `200` xuống chỉ khoảng `8–35` phép tính mỗi lần chạm.
3. **Khớp hình học 1:1 cho cả Hình tròn và Góc bo tròn (`RRect`):**
   - **Ghế `Standing` (hình tròn):** Kiểm tra $(x_w - c_x)^2 + (y_w - c_y)^2 \le (R + \varepsilon)^2$.
   - **Ghế `VIP` (`r = 7`) và `Standard` (`r = 5`):** Sau khi kiểm tra khung bao chữ nhật, điểm gần góc được chiếu vào tâm góc bo $(c_x, c_y) = (\text{clamp}(x_w, \text{left}+r, \text{right}-r),\; \text{clamp}(y_w, \text{top}+r, \text{bottom}-r))$ và kiểm tra $(x_w - c_x)^2 + (y_w - c_y)^2 \le (r + \varepsilon)^2$, loại bỏ chính xác vùng rìa ngoài cung bo tròn ở mức zoom cực đại.

---

## 7. Quản lý trạng thái và đồng bộ hai chiều

- **Nguồn dữ liệu thống nhất & Khôi phục sau Process Death:** `ConcertMapController` (`ValueNotifier<SeatMapRenderState>`) quản lý tập ghế chọn bằng `LinkedHashSet<String>` (chống trùng lặp tuyệt đối), ghế đặt mẫu, ghế đang kiểm tra, focus và `FilterState`. Màn hình tích hợp `RestorationMixin` của Flutter SDK để bảo toàn toàn bộ trạng thái cả khi xoay màn hình lẫn khi hệ điều hành Android thu hồi tiến trình nền.
- **Đồng bộ hai chiều Canvas ↔ Expandable Bottom Sheet:**
  - **Thu gọn:** Tóm tắt số ghế + tổng tiền giả lập, hoặc trạng thái ghế `Đã đặt`/`Đang khóa` vừa xem. Thông báo `SnackBar` sử dụng chế độ nổi (`floating`) tự căn lề phía trên Bottom Sheet nên không bao giờ che thanh vé.
  - **Mở rộng:** Cuộn mượt bằng `ListView.builder`, cho phép xóa từng ghế, **Xóa tất cả**, bấm **Đặt vé mẫu** (`selected → booked`), hoặc chạm vào dòng vé để trượt camera (`300ms`) kèm vòng sáng **Spotlight** (`1.2s`) và đường ngắm **Sightline** tới sân khấu.
- **Công cụ hỗ trợ:**
  - **Bảng chú thích (`LegendPanel`):** Thẻ nổi góc trên phải, không khóa màn hình nền nên người dùng vừa xem chú thích vừa thao tác trực tiếp trên sơ đồ.
  - **Bộ lọc & Tìm kiếm (`FilterSearchBar`):** Kết hợp lọc Khu vực + Trạng thái + Từ khóa mã ghế, hiển thị số lượng khớp `X/200`, nút `Xóa lọc` và thông báo rỗng rõ ràng.
  - **Reset View:** Chuyển động mượt `300ms` về `viewport.fit()`, bảo toàn nguyên vẹn bộ lọc và danh sách ghế đang chọn.

---

## 8. Tối ưu hiệu năng & Khả năng tiếp cận

1. **Ghi sẵn lớp nền tĩnh bằng `ui.Picture` (`SeatMapPaintCache`):** Toàn bộ 65 hạt sao nền, 8 mặt sàn vát góc + bóng đổ 2.5D, cụm sân khấu/catwalk/B-stage/FOH, hiệu ứng ánh sáng và 32 nhãn hàng `H1..H5` được ghi một lần duy nhất vào `ui.Picture` (`venuePicture` và `minimapBackdropPicture`). Mỗi khung hình `SeatMapPainter.paint()` chỉ tốn **1 lệnh GPU `canvas.drawPicture`** cho toàn bộ kiến trúc nền, và hoàn toàn không khởi tạo `Paint`, `Path`, `TextPainter` hay `Rect` trong vòng lặp vẽ ghế.
2. **Tách cô lập vùng vẽ lại (`RepaintBoundary` & `Listenable.merge`):** Thao tác Pan, Fling và Pinch-to-Zoom chỉ kích hoạt vẽ lại Canvas mà không rebuild cây Widget xung quanh; Minimap tra cứu ghế chọn trực tiếp từ `seatById` với độ phức tạp `O(k)` thay vì duyệt lại 200 ghế.
3. **Viewport Culling & Level of Detail (LOD):** Loại bỏ ghế nằm ngoài khung nhìn và chỉ hiển thị mã ghế khi `scale >= 1.35 * fitScale`.
4. **Khả năng tiếp cận (Accessibility):** `SeatMapPainter.semanticsBuilder` xuất các node ngữ nghĩa riêng cho từng ghế trên vùng nhìn cho TalkBack, đồng thời các thanh điều khiển cố định dùng `MediaQuery.withClampedTextScaling` chống tràn chữ ngay cả ở mức phóng chữ hệ thống `200%`.

---

## 9. Video minh họa

- **Đường dẫn video demo (01–05 phút):** [Xem video demo trên Google Drive](https://drive.google.com/file/d/1OGrKvSS0lOSpuyvyISvs7fNL9p5ANXXf/view?usp=sharing) (https://drive.google.com/file/d/1OGrKvSS0lOSpuyvyISvs7fNL9p5ANXXf/view?usp=sharing)

*(Nội dung minh họa trong video: Pan có quán tính & giới hạn biên, Pinch-to-Zoom đúng tâm 2 ngón, chọn/bỏ chọn ghế + đặt vé mẫu + chạm xem ghế đã đặt/khóa, mở thẻ Legend nổi vừa xem vừa chọn ghế, lọc & tìm kiếm mã ghế + trạng thái không có kết quả, mở rộng/cuộn Bottom Sheet & định vị spotlight, Reset View bảo toàn trạng thái, và xoay màn hình dọc ↔ ngang).*

---

## 10. Nhật ký sử dụng AI Agent

Trong quá trình thực hiện bài thi, sinh viên sử dụng AI Agent hỗ trợ theo đúng quy định của học phần, đồng thời trực tiếp đọc hiểu mã nguồn, kiểm tra chéo với đề bài, chạy kiểm thử và hiệu chỉnh các lỗi phát sinh:

| Giai đoạn / Agent | Nhiệm vụ giao cho AI Agent & Phần mã sinh/chỉnh sửa | Lỗi / Hạn chế của kết quả AI & Cách sinh viên kiểm tra, điều chỉnh |
| :--- | :--- | :--- |
| **M1 — Khởi tạo & Dữ liệu** *(Codex)* | Khởi tạo dự án Flutter Android, `.gitignore`, model `Seat`, `ZoneSection`, `ConcertMockData` (200 ghế, sân khấu, lối đi) và kiểm thử `test/data/`. | Bản scaffold mặc định thêm gói `flutter_lints` và quy tắc lint không hợp lệ; đã loại bỏ để chỉ dùng thuần Flutter SDK. Viết unit test kiểm tra đủ 200 mã ghế, tỷ lệ `124/52/24` và không chồng lấn hình học. |
| **M2 — Toán tọa độ & Hit-testing** *(Codex)* | Sinh `CameraTransform`, `CoordinateTransformer`, `ViewportClamper`, `HitTester` và bộ kiểm thử `test/engine/`. | Lớp `HitTester` trùng tên với tiện ích của `flutter_test`; đã điều chỉnh import `hide HitTester`. Kiểm thử khứ hồi tọa độ, giữ tâm focal zoom khi chạm biên min/max và hit-test tại biên ghế. |
| **M3 & M4 — Canvas Renderer & Gesture** *(Codex)* | Sinh `SeatMapPaintCache`, `SeatMapPainter`, `CameraController`, `ConcertMapController`, `InteractiveSeatCanvas` và widget test gesture. | Bản đầu tiên gọi `camera.fit()` ngay trong `LayoutBuilder` mỗi lần rebuild làm mất góc nhìn khi cập nhật UI; đã sửa thành chỉ khởi tạo `fit()` lần đầu và cập nhật sau frame khi kích thước thực sự đổi, đồng thời rebase mốc focal/scale khi đổi số ngón tay. |
| **M5 — Expandable Bottom Sheet & Spotlight** *(Codex)* | Sinh `SeatBottomSheet`, tính tổng tiền VND, xóa từng ghế, hiệu ứng focus camera `300ms` và vòng sáng spotlight `1.2s`. | Kéo mở Bottom Sheet từng làm đổi kích thước viewport khiến camera tự giật/zoom; đã tách viewport cố định theo toàn Canvas và chỉ truyền `bottomInset` khi tính mục tiêu focus. Hạ cỡ chữ mã ghế LOD xuống `9.0` (`letterSpacing: 0`) để không tràn ô `VP-C`. |
| **M6 & M7 — Lọc, Legend, Reset View & Tài liệu đầu** *(Codex)* | Sinh `FilterState`, `FilterSearchBar`, `LegendPanel`, thông báo rỗng, nút `Reset View` và bản nháp `README.md`. | Bàn phím ảo khi nhập tìm kiếm làm co chiều cao Canvas; đã cấu hình `resizeToAvoidBottomInset: false` và tự động ẩn bàn phím khi chạm/kéo bản đồ. Xác minh `Reset View` không xóa bộ lọc hay danh sách ghế đã chọn. |
| **Nâng cấp giao diện Matte, Zoom ngang & Minimap** *(Codex)* | Tinh chỉnh bảng màu `ConcertPalette`, hiệu ứng kiến trúc 2.5D, `FramedViewport`, `CameraZoomControls`, `SeatMapMinimap`, đường ngắm `Sightline` và phản hồi rung SDK. | Ở chế độ ngang, khung bao trong suốt của Bottom Sheet từng chắn vùng chạm hai ngón ở giữa màn hình và gây lỗi `setState` trong lúc build khi theo dõi chiều cao sheet; đã giới hạn chiều rộng dock phải `<= 320px` và cập nhật vị trí nút qua `addPostFrameCallback`. |
| **Rà soát đề thi & Nâng cấp toàn diện 10 hạng mục** *(Google Antigravity)* | Quét toàn bộ repo đối chiếu đề thi; dọn tệp thừa; nâng cấp kẹp biên bất đối xứng, đường cong khán đài, Hit-testing `RRect` phân cấp, `ui.Picture` cache, quán tính Fling, thẻ Legend nổi, `SnackBar` nổi, đặt vé mẫu, `RestorationMixin` và `Semantics`/`TextScaler`. | Khắc phục triệt để các điểm hạn chế trước đó: sửa `SnackBar` mặc định đè lên Bottom Sheet sang floating margin động; thay `AlertDialog` chặn bản đồ bằng thẻ `LegendPanel` nổi; loại bỏ sai số góc nhọn `Rect` bằng kiểm tra cung tròn `RRect`; ghi sẵn nền tĩnh vào `ui.Picture` và tra cứu `O(k)` trên Minimap; kiểm chứng lại toàn bộ bằng `dart analyze` và bộ test tự động mở rộng. |
