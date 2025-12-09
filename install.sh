#!/bin/bash
# Quick installer for Atlassian CLI Claude Skill

set -e

# Colors for output
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

print_success() { echo -e "${GREEN}✓${NC} $1"; }
print_info() { echo -e "${YELLOW}ℹ${NC} $1"; }

echo "Atlassian CLI Claude Skill Installer"
echo "====================================="
echo ""

# Determine installation location
if [ "$1" = "--project" ]; then
  INSTALL_DIR=".claude/skills"
  SCOPE="project-specific"
else
  INSTALL_DIR="$HOME/.claude/skills"
  SCOPE="user-level"
fi

print_info "Installing $SCOPE..."
print_info "Installation directory: $INSTALL_DIR"
echo ""

# Create skills directory if it doesn't exist
mkdir -p "$INSTALL_DIR"

# Clone or update
SKILL_DIR="$INSTALL_DIR/acli-claude-skill"

if [ -d "$SKILL_DIR" ]; then
  print_info "Skill already exists. Updating..."
  cd "$SKILL_DIR"
  git pull
else
  print_info "Cloning skill..."
  cd "$INSTALL_DIR"
  git clone https://github.com/doug-skinner/acli-claude-skill.git
fi

echo ""
print_success "Installation complete!"
echo ""
print_info "Next steps:"
echo "  1. Ensure 'acli' is installed:"
echo "     Visit https://developer.atlassian.com/cloud/acli/"
echo ""
echo "  2. Authenticate with Jira:"
echo "     Generate API token: https://id.atlassian.com/manage-profile/security/api-tokens"
echo "     Then run:"
echo "       echo YOUR_TOKEN | acli jira auth login \\"
echo "         --site 'yoursite.atlassian.net' \\"
echo "         --email 'your@email.com' \\"
echo "         --token"
echo ""
echo "  3. Restart Claude Code"
echo ""
echo "  4. Verify installation by asking Claude:"
echo "     \"List my Jira projects\""
echo ""

if [ "$SCOPE" = "user-level" ]; then
  print_info "This skill is now available in all your projects!"
else
  print_info "This skill is available in this project only."
fi
