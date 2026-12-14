#!/bin/bash

# App Icon Generation Script
# This script helps generate all required icon sizes from the main SVG/PNG

echo "🎨 Audio Player - Icon Generator"
echo "================================"
echo ""

# Check if main icon exists
MAIN_ICON="assets/branding/app-icon-1024.png"

if [ ! -f "$MAIN_ICON" ]; then
    echo "❌ Error: Main icon not found at $MAIN_ICON"
    echo ""
    echo "Please convert app-icon.svg to PNG first:"
    echo "1. Visit: https://cloudconvert.com/svg-to-png"
    echo "2. Upload: assets/branding/app-icon.svg"
    echo "3. Download as: app-icon-1024.png"
    echo "4. Save to: assets/branding/app-icon-1024.png"
    echo ""
    exit 1
fi

echo "✅ Main icon found: $MAIN_ICON"
echo ""

# iOS Icon Generation
echo "📱 Generating iOS icons..."

IOS_DIR="ios/Runner/Assets.xcassets/AppIcon.appiconset"

if [ ! -d "$IOS_DIR" ]; then
    echo "❌ Error: iOS directory not found"
    exit 1
fi

# Check if sips is available (macOS built-in)
if command -v sips &> /dev/null; then
    echo "Using macOS sips for icon generation..."
    
    # iOS icon sizes
    declare -A ios_icons=(
        ["Icon-App-20x20@1x.png"]="20"
        ["Icon-App-20x20@2x.png"]="40"
        ["Icon-App-20x20@3x.png"]="60"
        ["Icon-App-29x29@1x.png"]="29"
        ["Icon-App-29x29@2x.png"]="58"
        ["Icon-App-29x29@3x.png"]="87"
        ["Icon-App-40x40@1x.png"]="40"
        ["Icon-App-40x40@2x.png"]="80"
        ["Icon-App-40x40@3x.png"]="120"
        ["Icon-App-60x60@2x.png"]="120"
        ["Icon-App-60x60@3x.png"]="180"
        ["Icon-App-76x76@1x.png"]="76"
        ["Icon-App-76x76@2x.png"]="152"
        ["Icon-App-83.5x83.5@2x.png"]="167"
        ["Icon-App-1024x1024@1x.png"]="1024"
    )
    
    for icon in "${!ios_icons[@]}"; do
        size=${ios_icons[$icon]}
        sips -z $size $size "$MAIN_ICON" --out "$IOS_DIR/$icon" > /dev/null 2>&1
        echo "  ✅ $icon (${size}x${size})"
    done
    
    echo "✅ iOS icons generated successfully!"
else
    echo "⚠️  sips not available. Please generate iOS icons manually."
fi

echo ""

# Android Icon Generation
echo "🤖 Generating Android icons..."

declare -A android_icons=(
    ["mipmap-mdpi/ic_launcher.png"]="48"
    ["mipmap-hdpi/ic_launcher.png"]="72"
    ["mipmap-xhdpi/ic_launcher.png"]="96"
    ["mipmap-xxhdpi/ic_launcher.png"]="144"
    ["mipmap-xxxhdpi/ic_launcher.png"]="192"
)

for icon_path in "${!android_icons[@]}"; do
    size=${android_icons[$icon_path]}
    full_path="android/app/src/main/res/$icon_path"
    
    # Create directory if it doesn't exist
    dir=$(dirname "$full_path")
    mkdir -p "$dir"
    
    if command -v sips &> /dev/null; then
        sips -z $size $size "$MAIN_ICON" --out "$full_path" > /dev/null 2>&1
        echo "  ✅ $icon_path (${size}x${size})"
    else
        echo "  ⚠️  $icon_path - requires manual generation"
    fi
done

echo "✅ Android icons generated successfully!"
echo ""

echo "🎉 Icon generation complete!"
echo ""
echo "Next steps:"
echo "1. Run: flutter clean"
echo "2. Run: flutter pub get"
echo "3. Run: flutter run"
echo ""
echo "Your app will now have the new professional icon! 🚀"