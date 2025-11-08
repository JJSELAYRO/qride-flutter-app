# QRide Logo Setup Instructions

## Your Logo Integration Steps

### Step 1: Save Logo Files

Save your logo.PNG file in these locations with these exact names:

```
assets/images/qride_logo.png     (size: 512x512px recommended)
assets/images/qride_icon.png     (same file, size: 1024x1024px for app stores)
web-admin/favicon.png           (size: 32x32px or 64x64px)
```

### Step 2: Android App Icons

Create these files in android/app/src/main/res/:

```
mipmap-hdpi/ic_launcher.png      (72x72px)
mipmap-mdpi/ic_launcher.png      (48x48px)  
mipmap-xhdpi/ic_launcher.png     (96x96px)
mipmap-xxhdpi/ic_launcher.png    (144x144px)
mipmap-xxxhdpi/ic_launcher.png   (192x192px)
```

### Step 3: iOS App Icons (if building for iOS)

Create these files in ios/Runner/Assets.xcassets/AppIcon.appiconset/:

```
Icon-20.png          (20x20px)
Icon-20@2x.png       (40x40px)
Icon-20@3x.png       (60x60px)
Icon-29.png          (29x29px)
Icon-29@2x.png       (58x58px)
Icon-29@3x.png       (87x87px)
Icon-40.png          (40x40px)
Icon-40@2x.png       (80x80px)
Icon-40@3x.png       (120x120px)
Icon-60@2x.png       (120x120px)
Icon-60@3x.png       (180x180px)
Icon-76.png          (76x76px)
Icon-76@2x.png       (152x152px)
Icon-83.5@2x.png     (167x167px)
Icon-1024.png        (1024x1024px)
```

## Easy Method: Use Online Tools

### Option 1: App Icon Generator

1. Go to https://icon.kitchen or https://appicon.co
2. Upload your logo.PNG file
3. Download all sizes automatically
4. Copy files to the correct directories

### Option 2: Manual Resize

1. Use any image editor (Paint, GIMP, Photoshop, online tools)
2. Resize your logo to each required size
3. Save as PNG with transparent background if possible

## After Adding Logo Files

Run these commands:

```bash
flutter clean
flutter pub get
flutter run
```

Your logo will now appear in:

- App splash screen
- App launcher icon
- Web admin panel
- QR code generation watermark

## Verification

If the logo loads correctly, you'll see your blue shield logo instead of the fallback QR scanner
icon.