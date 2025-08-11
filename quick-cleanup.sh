#!/bin/bash

# QUICK CHAMPIONSHIP CLEANUP
# Fast and efficient reorganization

echo "🏈 QUICK CLEANUP OPERATION"
echo "========================="

WORKSPACE="/mnt/e/TerraFusion_Tauri_Master_Workspace/championship"
ARCHIVE="$WORKSPACE/ARCHIVE"
TIMESTAMP=$(date +%Y%m%d_%H%M%S)

# Essential directories to keep active
KEEP_DIRS="CORE PLATFORMS AI_SWARM DEPLOYMENT DOCS DATA ARCHIVE"

# Create archive for everything else
echo "📦 Creating archive structure..."
mkdir -p "$ARCHIVE"/{docs,scripts,reports,legacy,daily}

# Archive all MD files except README and CLAUDE
echo "📄 Archiving documentation..."
find . -maxdepth 1 -name "*.md" -type f | while read file; do
  basename=$(basename "$file")
  if [[ ! "$basename" =~ ^(README|CLAUDE)\.md$ ]]; then
    mv "$file" "$ARCHIVE/docs/" 2>/dev/null
  fi
done

# Archive all scripts except current cleanup
echo "📜 Archiving scripts..."
find . -maxdepth 1 -name "*.sh" -type f | while read file; do
  basename=$(basename "$file")
  if [[ "$basename" != "quick-cleanup.sh" ]]; then
    mv "$file" "$ARCHIVE/scripts/" 2>/dev/null
  fi
done

# Archive test results and reports
echo "📊 Archiving test results..."
find . -maxdepth 1 -type d -name "*test*" -o -name "*report*" | while read dir; do
  mv "$dir" "$ARCHIVE/reports/" 2>/dev/null
done

# Move daily work
if [ -d "TerraFusion_Daily_Work" ]; then
  echo "📅 Archiving daily work..."
  mv TerraFusion_Daily_Work "$ARCHIVE/daily/" 2>/dev/null
fi

# Archive old directories we don't need
echo "📁 Archiving legacy directories..."
for dir in */; do
  dirname=$(basename "$dir")
  # Keep only essential directories
  if [[ ! " $KEEP_DIRS " =~ " $dirname " ]] && [[ ! "$dirname" =~ ^\. ]]; then
    echo "  Archiving: $dirname"
    mv "$dir" "$ARCHIVE/legacy/" 2>/dev/null
  fi
done

# Count what we archived
ARCHIVED_COUNT=$(find "$ARCHIVE" -type f | wc -l)

# Create index
cat > "$ARCHIVE/index.json" << EOF
{
  "created": "$(date -Iseconds)",
  "archived_files": $ARCHIVED_COUNT,
  "categories": {
    "docs": $(ls -1 "$ARCHIVE/docs" 2>/dev/null | wc -l),
    "scripts": $(ls -1 "$ARCHIVE/scripts" 2>/dev/null | wc -l),
    "reports": $(ls -1 "$ARCHIVE/reports" 2>/dev/null | wc -l),
    "legacy": $(ls -1 "$ARCHIVE/legacy" 2>/dev/null | wc -l),
    "daily": $(find "$ARCHIVE/daily" -type f 2>/dev/null | wc -l)
  }
}
EOF

# Create package for F: drive
echo "📦 Creating archive package for F: drive..."
tar -czf "championship_archive_${TIMESTAMP}.tar.gz" ARCHIVE/

echo ""
echo "✅ CLEANUP COMPLETE!"
echo "==================="
echo "Archived: $ARCHIVED_COUNT files"
echo "Package: championship_archive_${TIMESTAMP}.tar.gz"
echo ""
echo "Current structure:"
ls -la | grep "^d" | grep -v "^\." | awk '{print "  📁 " $NF}'
echo ""
echo "Archive ready to move to F: drive"