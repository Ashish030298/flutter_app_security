#!/bin/bash

# Flutter App Security - Publish Script
# This script helps you publish the package to pub.dev

set -e

echo "=========================================="
echo "  Flutter App Security - Publish Script"
echo "=========================================="
echo ""

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Check if flutter is installed
if ! command -v flutter &> /dev/null; then
    echo -e "${RED}Error: Flutter is not installed or not in PATH${NC}"
    exit 1
fi

# Step 1: Clean and get dependencies
echo -e "${YELLOW}Step 1: Cleaning and getting dependencies...${NC}"
flutter clean
flutter pub get
echo -e "${GREEN}✓ Dependencies installed${NC}"
echo ""

# Step 2: Run analyzer
echo -e "${YELLOW}Step 2: Running Flutter analyzer...${NC}"
flutter analyze
if [ $? -eq 0 ]; then
    echo -e "${GREEN}✓ No analysis issues${NC}"
else
    echo -e "${RED}✗ Analysis issues found. Please fix before publishing.${NC}"
    exit 1
fi
echo ""

# Step 3: Run tests
echo -e "${YELLOW}Step 3: Running tests...${NC}"
flutter test
if [ $? -eq 0 ]; then
    echo -e "${GREEN}✓ All tests passed${NC}"
else
    echo -e "${RED}✗ Tests failed. Please fix before publishing.${NC}"
    exit 1
fi
echo ""

# Step 4: Format code
echo -e "${YELLOW}Step 4: Formatting code...${NC}"
dart format lib/ test/ --set-exit-if-changed || true
echo -e "${GREEN}✓ Code formatted${NC}"
echo ""

# Step 5: Check publish requirements
echo -e "${YELLOW}Step 5: Checking publish requirements...${NC}"
flutter pub publish --dry-run
if [ $? -eq 0 ]; then
    echo -e "${GREEN}✓ Package is ready to publish${NC}"
else
    echo -e "${RED}✗ Publish check failed. Please fix issues above.${NC}"
    exit 1
fi
echo ""

# Step 6: Confirm and publish
echo "=========================================="
echo -e "${GREEN}All checks passed!${NC}"
echo "=========================================="
echo ""
echo "Ready to publish to pub.dev"
echo ""
read -p "Do you want to publish now? (y/N): " confirm

if [[ $confirm == [yY] || $confirm == [yY][eE][sS] ]]; then
    echo ""
    echo -e "${YELLOW}Publishing to pub.dev...${NC}"
    flutter pub publish
    echo ""
    echo -e "${GREEN}=========================================="
    echo "  Package published successfully!"
    echo "==========================================${NC}"
else
    echo ""
    echo "Publish cancelled. You can publish manually with:"
    echo "  flutter pub publish"
fi
