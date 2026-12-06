# Kho Đất — Ứng dụng Mobile (`com.khodat.app`)

Ứng dụng Flutter (Android & iOS) cho nền tảng ký gửi và tìm kiếm bất động sản **Kho Đất** (`khodat.com`).

## 1. Test nhanh trên điện thoại thật qua Wi-Fi (Quét mã QR như Expo)

```bash
cd mobile
./scripts/run_wifi_preview.sh
```

- Tự động bật local CORS proxy (chuyển tiếp an toàn sang `https://backend.khodat.com/api`, không cần sửa server).
- Tự mở trang mã QR tại `http://localhost:8098/qr` → giơ Camera iPhone/Android (cùng Wi-Fi) quét để mở app ngay lập tức.

## 2. Chạy trên iOS Simulator (Khuyên dùng khi dev trên Mac)

```bash
cd mobile
./scripts/run_ios_sim.sh
```

*(Có thể truyền tên máy ảo khác, ví dụ: `./scripts/run_ios_sim.sh "iPhone 17 Pro Max"`.)*

## 3. Build file APK cài trực tiếp lên điện thoại Android

```bash
cd mobile
./scripts/build_apk.sh
```

File xuất ra tại `build/app/outputs/flutter-apk/app-release.apk`.

## 4. Kiểm thử & Phân tích mã nguồn

```bash
cd mobile
flutter analyze
flutter test
```
