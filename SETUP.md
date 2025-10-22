# Quick Setup Guide

## Prerequisites Check

Before you begin, ensure you have:

- [ ] Flutter SDK installed (version >=3.0.0)
- [ ] Android Studio or Xcode installed
- [ ] A physical Android or iOS device (recommended for camera testing)
- [ ] USB cable for device connection

## Step-by-Step Setup

### 1. Verify Flutter Installation

```bash
flutter doctor -v
```

Expected output should show:
- ✓ Flutter (Channel stable, version 3.x.x)
- ✓ Android toolchain
- ✓ Xcode (macOS only)
- ✓ VS Code or Android Studio

### 2. Install Dependencies

```bash
# Navigate to project directory
cd bundok-business

# Get all dependencies
flutter pub get
```

### 3. Configure Device Permissions

#### For Android:

Permissions are already configured in `android/app/src/main/AndroidManifest.xml`.

**Enable USB Debugging:**
1. Go to Settings > About Phone
2. Tap "Build Number" 7 times to enable Developer Mode
3. Go to Settings > Developer Options
4. Enable "USB Debugging"

#### For iOS:

Permissions are already configured in `ios/Runner/Info.plist`.

**Trust Your Computer:**
1. Connect iPhone via USB
2. Unlock your device
3. Tap "Trust" when prompted

### 4. Connect Your Device

```bash
# Check connected devices
flutter devices
```

You should see your device listed.

### 5. Run the App

```bash
# Run in debug mode
flutter run

# Or run in release mode (better performance)
flutter run --release
```

### 6. Grant Permissions

When you first launch the app:
1. Tap "Scan Receipt"
2. Grant camera permission when prompted
3. Grant storage permission if requested

## Troubleshooting

### Issue: "No devices found"

**Solution:**
- Ensure device is connected via USB
- Enable USB debugging (Android)
- Trust computer (iOS)
- Try a different USB cable or port

### Issue: "Camera permission denied"

**Solution:**
- Go to device Settings > Apps > Bundok Business > Permissions
- Enable Camera permission
- Restart the app

### Issue: Build fails

**Solution:**
```bash
flutter clean
flutter pub get
flutter run
```

### Issue: iOS code signing error

**Solution:**
1. Open `ios/Runner.xcworkspace` in Xcode
2. Select Runner target
3. Go to "Signing & Capabilities"
4. Select your development team

## Testing the Scanner

### Best Practices for Testing:

1. **Lighting**: Test in well-lit environment
2. **Background**: Use a contrasting background (e.g., white paper on dark table)
3. **Focus**: Keep camera steady for 1-2 seconds
4. **Distance**: Hold device 6-10 inches from receipt
5. **Angle**: Shoot straight down, avoid angles

### Sample Test Cases:

1. **Clear Receipt**: Standard store receipt with good print quality
2. **Faded Receipt**: Older receipt with faded text
3. **Crumpled Receipt**: Slightly wrinkled receipt
4. **Low Light**: Test in dim lighting conditions
5. **Different Languages**: Test with French or Arabic receipts

## Development Workflow

### Hot Reload

While the app is running:
- Press `r` in terminal for hot reload
- Press `R` for hot restart
- Press `q` to quit

### Debugging

```bash
# View real-time logs
flutter logs

# Run with verbose logging
flutter run -v
```

### Building for Production

```bash
# Android APK
flutter build apk --release

# Android App Bundle
flutter build appbundle --release

# iOS
flutter build ios --release
```

## Project Structure Quick Reference

```
lib/
├── main.dart                    # Start here
├── screens/scan_screen.dart     # Main UI
├── services/ocr_service.dart    # OCR logic
├── models/document_model.dart   # Data models
└── theme/app_theme.dart         # Customize colors
```

## Common Commands

```bash
# Install dependencies
flutter pub get

# Run app
flutter run

# Run tests
flutter test

# Format code
flutter format .

# Analyze code
flutter analyze

# Clean build
flutter clean

# Check dependencies
flutter pub outdated

# Upgrade dependencies
flutter pub upgrade
```

## Next Steps

1. ✅ Complete setup above
2. ✅ Run the app on your device
3. ✅ Test scanning a receipt
4. ✅ Check scan history
5. 📖 Read the full README.md
6. 🔧 Customize theme/colors
7. 🌍 Add new languages (optional)
8. 🚀 Integrate with backend (optional)

## Need Help?

1. Check README.md for detailed documentation
2. Review code comments in source files
3. Check Flutter documentation: https://flutter.dev/docs
4. Review package documentation:
   - cunning_document_scanner: https://pub.dev/packages/cunning_document_scanner
   - google_mlkit_text_recognition: https://pub.dev/packages/google_mlkit_text_recognition

## Quick Tips

💡 **Performance**: Always test on a physical device for accurate camera/OCR performance

💡 **Permissions**: If permissions don't work, uninstall and reinstall the app

💡 **OCR Quality**: Higher resolution images = better OCR results

💡 **Battery**: OCR processing is CPU-intensive, test with device plugged in

💡 **Storage**: Scanned images are stored in app's document directory

---

**Setup Time**: ~10-15 minutes  
**First Build**: May take 2-5 minutes  
**Subsequent Runs**: 30-60 seconds
