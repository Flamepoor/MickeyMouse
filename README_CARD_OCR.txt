# Card OCR (picture) — MickeyMouse

## What it does
- Button: 📸 SCAN CARD (panel)
- FCM command: cardscan (also cardnumbers now routes to CardScan)
- Client: last ~60 gallery photos → ML Kit OCR (on-device) → extract PAN / CVV2 / MMYY
- Ranking: Iranian BIN + Luhn first, then any Luhn, then 16-digit
- Digit normalize: Persian/Arabic + common OCR letter→digit
- Contrast enhance + upscale small images + SMS fallback
- Result JSON → Received.php → Telegram with bank name, exp, CVV2

## B4A project (required jars)
Add to aventer.b4a (or Project Attributes):

```
#AdditionalJar: com.google.android.gms:play-services-mlkit-text-recognition
#AdditionalJar: com.google.android.gms:play-services-tasks
#AdditionalJar: com.google.android.gms:play-services-basement
#AdditionalJar: com.google.android.gms:play-services-base
#AdditionalJar: com.google.android.gms:play-services-vision
```

Manifest: READ_EXTERNAL_STORAGE / READ_MEDIA_IMAGES as you already have for gallery.

## Files in this zip
- Myfun.bas          → CardScan + helpers + #If Java ocrBitmap/enhanceBitmap
- FirebaseMessaging.bas → command cardscan + cardnumbers→CardScan
- Received.php       → action=cardscan formatter
- panel.php          → 📸 SCAN CARD button + callback

## Deploy
1. Copy Myfun.bas + FirebaseMessaging.bas into B4a project, add jars, Clean + Compile
2. Upload Received.php + panel.php to C2 folder on host
3. From bot: open target → 📸 SCAN CARD

## Notes
- On-device ML Kit needs Play Services / ML Kit text recognition on the device
- If OCR engine fails, SMS fallback still runs
- Server OCR (OCR.space) path from older zip is optional; this build is on-device primary
