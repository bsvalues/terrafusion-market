#!/bin/bash
# Generate proper icons for all TerraFusion applications
# Requires: ImageMagick or similar tool

echo "🎨 Generating TerraFusion Icons"

# TerraFusion brand colors
BG_COLOR="#1a1a2e"  # Dark background
FG_COLOR="#0f9d58"  # TerraFusion green
ACCENT="#4285f4"    # Blue accent

# Function to generate icon set for an app
generate_icon_set() {
    local app_name=$1
    local app_short=$2
    local output_dir=$3
    
    echo "Creating icons for $app_name..."
    
    # Generate multiple sizes
    for size in 16 32 64 128 256 512; do
        convert -size ${size}x${size} \
            -background "$BG_COLOR" \
            -fill "$FG_COLOR" \
            -gravity center \
            -pointsize $((size/3)) \
            -font Arial-Bold \
            label:"$app_short" \
            "$output_dir/${size}x${size}.png" 2>/dev/null || {
                echo "   Install ImageMagick to auto-generate icons"
                return 1
            }
    done
    
    # Create ico file from multiple sizes
    convert "$output_dir/16x16.png" "$output_dir/32x32.png" \
            "$output_dir/64x64.png" "$output_dir/128x128.png" \
            "$output_dir/256x256.png" \
            "$output_dir/icon.ico" 2>/dev/null
    
    # Create macOS icns
    png2icns "$output_dir/icon.icns" "$output_dir/512x512.png" 2>/dev/null || {
        echo "   Install png2icns for macOS icons"
    }
    
    echo "   ✅ Generated icon set for $app_name"
}

# Example usage:
# generate_icon_set "Terra Agent" "TA" "./apps/01-terra-agent/src-tauri/icons"

echo "🏆 Icon generation template created"
echo "Install ImageMagick: sudo apt-get install imagemagick"
echo "Install png2icns: brew install png2icns (macOS)"
