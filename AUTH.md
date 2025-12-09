# Authentication and Configuration Guide

Complete guide to authenticating and configuring Atlassian CLI (acli) for Jira Cloud and organization administration.

## Table of Contents
- [Installation](#installation)
- [Authentication Methods](#authentication-methods)
- [Initial Setup](#initial-setup)
- [Managing Multiple Accounts](#managing-multiple-accounts)
- [Configuration](#configuration)
- [Troubleshooting](#troubleshooting)
- [Security Best Practices](#security-best-practices)

## Installation

### macOS

**Download from Atlassian:**
```bash
# Visit https://developer.atlassian.com/cloud/acli/
# Download the macOS installer
# Follow installation prompts
```

**Verify installation:**
```bash
acli --version
# Should display: Atlassian CLI version x.x.x
```

### Linux

**Download binary:**
```bash
# Visit https://developer.atlassian.com/cloud/acli/
# Download the Linux binary for your architecture
# Make executable and move to PATH

chmod +x acli
sudo mv acli /usr/local/bin/
```

**Verify installation:**
```bash
acli --version
```

### Windows

**Download installer:**
```bash
# Visit https://developer.atlassian.com/cloud/acli/
# Download Windows installer
# Run installer and follow prompts
```

**Verify installation:**
```powershell
acli --version
```

## Authentication Methods

Atlassian CLI supports three authentication methods:

### 1. API Token (Recommended for Jira)

API tokens provide secure access to Jira Cloud without sharing your password.

**Step 1: Generate API Token**

1. Visit [Atlassian API Tokens](https://id.atlassian.com/manage-profile/security/api-tokens)
2. Click "Create API token"
3. Give it a descriptive label (e.g., "acli-access")
4. Copy the token immediately (you won't be able to see it again)

**Step 2: Authenticate**

```bash
# Store token in environment variable (recommended)
export JIRA_API_TOKEN="your-token-here"

# Authenticate with acli
echo $JIRA_API_TOKEN | acli jira auth login \
  --site "yoursite.atlassian.net" \
  --email "your@email.com" \
  --token
```

**Or authenticate directly:**
```bash
# You'll be prompted to paste the token
acli jira auth login \
  --site "yoursite.atlassian.net" \
  --email "your@email.com" \
  --token
# Paste token when prompted
```

### 2. OAuth (Browser-based)

OAuth provides broader access and is useful for application integrations.

**Authenticate with OAuth:**
```bash
# This will open your browser
acli jira auth login --web

# In browser:
# 1. Select your Atlassian site
# 2. Approve the requested permissions
# 3. Return to terminal
```

**OAuth benefits:**
- No need to manage API tokens
- Automatic token refresh
- Granular permission control

### 3. Admin API Key

Required for organization-level administration tasks.

**Step 1: Create Admin API Key**

Follow Atlassian's documentation to create an organization admin API key:
- Visit Atlassian Admin console
- Navigate to API keys section
- Create new API key with appropriate permissions

**Step 2: Authenticate**

```bash
acli admin auth login
# Follow prompts to enter API key
```

## Initial Setup

### First-time Configuration

**1. Install acli**
```bash
# Verify installation
acli --version
```

**2. Authenticate with Jira**
```bash
# Using API token (recommended)
export JIRA_API_TOKEN="your-token-here"
export JIRA_SITE="yoursite.atlassian.net"
export JIRA_EMAIL="your@email.com"

echo $JIRA_API_TOKEN | acli jira auth login \
  --site "$JIRA_SITE" \
  --email "$JIRA_EMAIL" \
  --token
```

**3. Verify authentication**
```bash
acli jira auth status

# Should display:
# Logged in as: your@email.com
# Site: yoursite.atlassian.net
# Authentication type: API Token
```

**4. Test with a simple command**
```bash
# List your projects
acli jira project list

# Search for your issues
acli jira workitem search --jql "assignee = currentUser()"
```

### Environment Variables

Set up environment variables for easier authentication:

**Bash/Zsh (.bashrc or .zshrc):**
```bash
# Atlassian/Jira Configuration
export JIRA_SITE="yoursite.atlassian.net"
export JIRA_EMAIL="your@email.com"
export JIRA_API_TOKEN="your-token-here"

# Alias for quick login
alias jira-login='echo $JIRA_API_TOKEN | acli jira auth login --site "$JIRA_SITE" --email "$JIRA_EMAIL" --token'
alias jira-status='acli jira auth status'
```

**Fish (.config/fish/config.fish):**
```fish
# Atlassian/Jira Configuration
set -gx JIRA_SITE "yoursite.atlassian.net"
set -gx JIRA_EMAIL "your@email.com"
set -gx JIRA_API_TOKEN "your-token-here"
```

**Windows PowerShell:**
```powershell
# Add to PowerShell profile
$env:JIRA_SITE = "yoursite.atlassian.net"
$env:JIRA_EMAIL = "your@email.com"
$env:JIRA_API_TOKEN = "your-token-here"
```

### Secure Token Storage

**Using system keychain (macOS):**
```bash
# Store token in keychain
security add-generic-password \
  -s "acli-jira-token" \
  -a "$USER" \
  -w "your-token-here"

# Retrieve token when needed
export JIRA_API_TOKEN=$(security find-generic-password -s "acli-jira-token" -a "$USER" -w)

# Then authenticate
echo $JIRA_API_TOKEN | acli jira auth login --site "$JIRA_SITE" --email "$JIRA_EMAIL" --token
```

**Using pass (Linux):**
```bash
# Initialize password store
pass init your-gpg-key-id

# Store token
pass insert acli/jira-token

# Retrieve token when needed
export JIRA_API_TOKEN=$(pass show acli/jira-token)

# Then authenticate
echo $JIRA_API_TOKEN | acli jira auth login --site "$JIRA_SITE" --email "$JIRA_EMAIL" --token
```

**Using .env file (not recommended for production):**
```bash
# Create .env file
cat > ~/.acli/.env << EOF
JIRA_SITE="yoursite.atlassian.net"
JIRA_EMAIL="your@email.com"
JIRA_API_TOKEN="your-token-here"
EOF

# Restrict permissions
chmod 600 ~/.acli/.env

# Source in your shell
source ~/.acli/.env
```

## Managing Multiple Accounts

### Switching Between Accounts

If you work with multiple Jira instances or accounts:

**List available accounts:**
```bash
acli jira auth status
```

**Switch accounts:**
```bash
acli jira auth switch

# Interactive prompt:
# Select account:
# 1) user1@example.com (site1.atlassian.net)
# 2) user2@example.com (site2.atlassian.net)
# Enter number: 1
```

**Verify active account:**
```bash
acli jira auth status
```

### Multiple Authentication Types

**Jira authentication:**
```bash
acli jira auth login --site "site1.atlassian.net" --email "user@example.com" --token
```

**Admin authentication (separate):**
```bash
acli admin auth login
```

**Check both:**
```bash
# Check Jira auth
acli jira auth status

# Check admin auth
acli admin auth status
```

### Account-specific Aliases

Create aliases for different accounts:

```bash
# Personal account
alias jira-personal='echo $JIRA_PERSONAL_TOKEN | acli jira auth login --site "personal.atlassian.net" --email "personal@example.com" --token'

# Work account
alias jira-work='echo $JIRA_WORK_TOKEN | acli jira auth login --site "company.atlassian.net" --email "work@company.com" --token'

# Client account
alias jira-client='echo $JIRA_CLIENT_TOKEN | acli jira auth login --site "client.atlassian.net" --email "consultant@company.com" --token'
```

## Configuration

### Shell Aliases for Common Operations

Add to your shell configuration file:

```bash
# Authentication shortcuts
alias jira-login='echo $JIRA_API_TOKEN | acli jira auth login --site "$JIRA_SITE" --email "$JIRA_EMAIL" --token'
alias jira-logout='acli jira auth logout'
alias jira-status='acli jira auth status'
alias jira-switch='acli jira auth switch'

# Common queries
alias jira-mine='acli jira workitem search --jql "assignee = currentUser() AND status != Done"'
alias jira-todo='acli jira workitem search --jql "assignee = currentUser() AND status = \"To Do\""'
alias jira-progress='acli jira workitem search --jql "assignee = currentUser() AND status = \"In Progress\""'

# Quick actions
alias jira-create-bug='acli jira workitem create --project PROJ --type Bug'
alias jira-create-task='acli jira workitem create --project PROJ --type Task'
alias jira-create-story='acli jira workitem create --project PROJ --type Story'

# Admin shortcuts
alias admin-login='acli admin auth login'
alias admin-status='acli admin auth status'
```

### Default Project Configuration

Create a configuration script for project defaults:

```bash
#!/bin/bash
# ~/.acli/config.sh

# Default project
export ACLI_DEFAULT_PROJECT="PROJ"

# Default issue type
export ACLI_DEFAULT_TYPE="Task"

# Helper functions
jira_create() {
  acli jira workitem create \
    --project "${ACLI_DEFAULT_PROJECT}" \
    --type "${ACLI_DEFAULT_TYPE}" \
    --summary "$1" \
    "${@:2}"
}

jira_view() {
  acli jira workitem view --key "$1"
}

jira_edit() {
  local key="$1"
  shift
  acli jira workitem edit --key "$key" "$@"
}
```

Source in your shell:
```bash
source ~/.acli/config.sh

# Now use helper functions
jira_create "New task summary" --description "Task description"
jira_view "PROJ-123"
jira_edit "PROJ-123" --summary "Updated summary"
```

### Output Formatting Preferences

Set default output formats:

```bash
# Add to shell config
export ACLI_OUTPUT_FORMAT="table"  # Options: table, json, csv

# Use in commands
acli jira workitem search --jql "project = PROJ" --output "$ACLI_OUTPUT_FORMAT"
```

## Troubleshooting

### Authentication Issues

**Problem: "Authentication failed"**

```bash
# Check authentication status
acli jira auth status

# Common causes:
# 1. Expired or invalid API token
# 2. Incorrect email address
# 3. Wrong site URL
# 4. Network connectivity issues

# Solution: Re-authenticate
acli jira auth logout
echo $JIRA_API_TOKEN | acli jira auth login --site "$JIRA_SITE" --email "$JIRA_EMAIL" --token
```

**Problem: "Unauthorized" error**

```bash
# Verify credentials
echo "Site: $JIRA_SITE"
echo "Email: $JIRA_EMAIL"

# Check API token is valid
# Visit https://id.atlassian.com/manage-profile/security/api-tokens
# Verify token exists and hasn't been revoked

# Try re-generating token and re-authenticating
```

**Problem: "Site not found"**

```bash
# Verify site URL format
# Correct: yoursite.atlassian.net
# Incorrect: https://yoursite.atlassian.net
# Incorrect: yoursite.atlassian.net/

# Re-authenticate with correct URL
echo $JIRA_API_TOKEN | acli jira auth login \
  --site "yoursite.atlassian.net" \
  --email "$JIRA_EMAIL" \
  --token
```

### Token Issues

**Problem: Token not working after creation**

```bash
# Wait a few minutes for token to propagate
sleep 60

# Try authenticating again
echo $JIRA_API_TOKEN | acli jira auth login --site "$JIRA_SITE" --email "$JIRA_EMAIL" --token
```

**Problem: Token expired**

```bash
# API tokens don't expire automatically, but can be revoked
# Visit https://id.atlassian.com/manage-profile/security/api-tokens
# Check if token still exists
# If missing, create new token and update environment variable

# Generate new token, then:
export JIRA_API_TOKEN="new-token-here"
echo $JIRA_API_TOKEN | acli jira auth login --site "$JIRA_SITE" --email "$JIRA_EMAIL" --token
```

### Multiple Account Issues

**Problem: Wrong account being used**

```bash
# Check current account
acli jira auth status

# Switch to correct account
acli jira auth switch

# Or logout and login with correct account
acli jira auth logout
echo $CORRECT_TOKEN | acli jira auth login --site "correct-site.atlassian.net" --email "correct@email.com" --token
```

### Permission Issues

**Problem: "Permission denied" errors**

```bash
# Common causes:
# 1. Not logged in as admin for admin operations
# 2. Insufficient project permissions
# 3. API token doesn't have required scopes

# For admin operations, use admin auth:
acli admin auth login

# For project operations, verify permissions in Jira web UI:
# - Project settings → Permissions
# - Verify your role has required permissions

# For API token issues:
# - Recreate token through Atlassian account settings
# - Ensure OAuth has required scopes if using --web login
```

### Network Issues

**Problem: Connection timeouts**

```bash
# Check network connectivity
ping yoursite.atlassian.net

# Check if behind proxy
echo $HTTP_PROXY
echo $HTTPS_PROXY

# If behind proxy, configure:
export HTTPS_PROXY="http://proxy.company.com:8080"
acli jira auth login --web
```

**Problem: SSL/TLS errors**

```bash
# Verify SSL certificates
curl -I https://yoursite.atlassian.net

# If corporate SSL inspection:
# May need to configure certificate bundle
# Contact IT for certificate bundle location
```

## Security Best Practices

### Token Management

**1. Never commit tokens to version control**

```bash
# Add to .gitignore
echo ".env" >> .gitignore
echo ".acli/" >> .gitignore
echo "*.token" >> .gitignore
```

**2. Use environment variables**

```bash
# Store in shell config (not in scripts)
export JIRA_API_TOKEN="token-here"

# Or use secure storage
# macOS: Keychain
# Linux: pass, KeePassXC
# Windows: Credential Manager
```

**3. Rotate tokens regularly**

```bash
# Every 90 days, generate new token:
# 1. Visit https://id.atlassian.com/manage-profile/security/api-tokens
# 2. Create new token
# 3. Update environment variable
# 4. Re-authenticate
# 5. Revoke old token
```

**4. Use least-privilege principle**

```bash
# For admin tasks, use admin auth
acli admin auth login

# For regular tasks, use regular Jira auth
acli jira auth login --web

# Don't use admin credentials for regular operations
```

### Account Security

**1. Enable 2FA on Atlassian account**

- Visit [Atlassian Account Security](https://id.atlassian.com/manage-profile/security)
- Enable two-factor authentication
- API tokens work with 2FA enabled

**2. Review active sessions regularly**

```bash
# List authentication status
acli jira auth status
acli admin auth status

# Logout when not needed
acli jira auth logout
```

**3. Monitor API token usage**

- Visit Atlassian API tokens page regularly
- Check "Last used" timestamp
- Revoke unused tokens
- Remove old/forgotten tokens

### Audit Trail

**Keep a log of authentication events:**

```bash
#!/bin/bash
# ~/.acli/audit-login.sh

LOG_FILE="$HOME/.acli/auth.log"

jira_login() {
  echo "[$(date '+%Y-%m-%d %H:%M:%S')] Login attempt for $JIRA_EMAIL at $JIRA_SITE" >> "$LOG_FILE"
  echo $JIRA_API_TOKEN | acli jira auth login --site "$JIRA_SITE" --email "$JIRA_EMAIL" --token
  if [ $? -eq 0 ]; then
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] Login successful" >> "$LOG_FILE"
  else
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] Login failed" >> "$LOG_FILE"
  fi
}

jira_logout() {
  echo "[$(date '+%Y-%m-%d %H:%M:%S')] Logout" >> "$LOG_FILE"
  acli jira auth logout
}
```

## Quick Reference

### Common Authentication Commands

```bash
# Jira authentication
acli jira auth login --site "site.atlassian.net" --email "user@example.com" --token
acli jira auth login --web              # OAuth
acli jira auth status                   # Check status
acli jira auth switch                   # Switch accounts
acli jira auth logout                   # Logout

# Admin authentication
acli admin auth login                   # Login as admin
acli admin auth status                  # Check admin status
acli admin auth logout                  # Logout from admin

# RovoDev authentication (Beta)
acli rovodev auth login
acli rovodev auth status
acli rovodev auth logout
```

### Authentication Workflow

```bash
# 1. Set environment variables
export JIRA_SITE="yoursite.atlassian.net"
export JIRA_EMAIL="your@email.com"
export JIRA_API_TOKEN="your-token"

# 2. Authenticate
echo $JIRA_API_TOKEN | acli jira auth login --site "$JIRA_SITE" --email "$JIRA_EMAIL" --token

# 3. Verify
acli jira auth status

# 4. Use acli
acli jira project list
acli jira workitem search --jql "assignee = currentUser()"

# 5. Logout when done
acli jira auth logout
```

### Environment Setup Script

```bash
#!/bin/bash
# setup-acli.sh - One-time setup script

echo "Atlassian CLI Setup"
echo "==================="

# Check if acli is installed
if ! command -v acli &> /dev/null; then
  echo "Error: acli is not installed"
  echo "Visit https://developer.atlassian.com/cloud/acli/"
  exit 1
fi

echo "acli version: $(acli --version)"
echo ""

# Get credentials
read -p "Atlassian site (e.g., yoursite.atlassian.net): " SITE
read -p "Email address: " EMAIL
read -sp "API token: " TOKEN
echo ""

# Store in environment
cat >> ~/.bashrc << EOF

# Atlassian CLI Configuration
export JIRA_SITE="$SITE"
export JIRA_EMAIL="$EMAIL"
export JIRA_API_TOKEN="$TOKEN"
alias jira-login='echo \$JIRA_API_TOKEN | acli jira auth login --site "\$JIRA_SITE" --email "\$JIRA_EMAIL" --token'
EOF

echo "Configuration added to ~/.bashrc"
echo "Run 'source ~/.bashrc' to apply"
echo "Then run 'jira-login' to authenticate"
```

## Next Steps

After setting up authentication:

1. **Test your setup**:
   ```bash
   acli jira project list
   acli jira workitem search --jql "assignee = currentUser()"
   ```

2. **Explore work item management**: See [WORKITEM.md](WORKITEM.md)

3. **Learn project operations**: See [PROJECT.md](PROJECT.md)

4. **Explore team workflows**: See [TEAM.md](TEAM.md)

5. **Optimize for solo development**: See [SOLO-DEV.md](SOLO-DEV.md)
