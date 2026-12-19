# B4a_Dropper — VPN Blind + PackageInstaller Session

دراپر سبک برای نصب payload (همان MickeyMouse / B4a) بدون عبور مستقیم از UI استور.

## جریان
1. نصب دراپر (مانیفست سبک — بدون SMS/Contacts)
2. کاربر اجازه VPN می‌دهد (یک‌بار)
3. `VpnBlind` ترافیک `com.android.vending` + GMS را به blackhole می‌فرستد
4. `SessionInstall` فایل payload.apk را با PackageInstaller.Session نصب می‌کند
5. VPN خاموش → payload بالا می‌آید

## فایل‌ها
| فایل | نقش |
|------|------|
| `dropper.b4a` | پروژه اصلی دراپر |
| `VpnBlind.bas` | VpnService — sink ترافیک vending/GMS |
| `SessionInstall.bas` | نصب APK از مسیر فایل با Session API |
| `Files/payload.apk` | (خودت بعد از بیلد B4a قرار بده) |

## ساخت
1. پروژه `B4a` را Compile کن → APK را به `B4a_Dropper/Files/payload.apk` کپی کن
2. `dropper.b4a` را باز کن — Package name جدا و label مجزا
3. Clean + Compile (Release)
4. روی دستگاه واقعی با Play Protect روشن تست کن

## مجوزهای لازم
- `BIND_VPN_SERVICE`
- `INTERNET`
- `REQUEST_INSTALL_PACKAGES` (API 26+)
- اجازهِ کاربر برای VPN (دیالوگ سیستم)

## نکات
- VPN فقط اسکن کلود را می‌بندد؛ heuristic محلی ممکن است هنوز Warn بدهد.
- بعد از commit شدن Session، VPN را خاموش کن تا FCM/شبکه عادی payload قطع نشود.
- Package name دراپر باید با payload فرق کند.
