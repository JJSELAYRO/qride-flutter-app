# QRide Assets Directory

## Images Directory Structure

This directory contains all image assets for the QRide application.

### Logo Assets

#### qride_logo.png (REQUIRED)

- **Purpose**: Official QRide company logo for app icons, splash screens, and branding
- **Specifications**:
    - Format: PNG with transparency
    - Size: 512x512 pixels (minimum 192x192)
    - Colors: Blue (#007BFF), Green (#28A745), White (#FFFFFF)
    - Background: Transparent

- **Design Elements**:
    - Blue shield background with rounded corners
    - White QR code pattern in upper portion
    - White checkmark verification symbol
    - Green leaf/safety elements at bottom
    - Clean, modern design aesthetic

- **Usage**:
    - Mobile app launcher icon (Android/iOS)
    - Splash screen center logo
    - Web app favicon and header logo
    - In-app branding elements

#### Branding Guidelines

- Primary Color: #007BFF (QRide Blue)
- Secondary Color: #004E92 (Navy Blue)
- Accent Color: #28A745 (Trust Green)
- App Name: "QRide"
- Tagline: "Safe Rides, Peace of Mind"

#### File Placement

```
assets/images/
├── qride_logo.png          # Main logo (512x512)
├── qride_logo_small.png    # Small logo (64x64) - optional
├── qride_logo_icon.png     # Icon only (192x192) - optional
└── README.md               # This file
```

To add the official logo:

1. Save the QRide logo as `qride_logo.png`
2. Ensure it meets the specifications above
3. Place it in `assets/images/qride_logo.png`
4. Run `flutter pub get` and `flutter pub run flutter_launcher_icons:main`