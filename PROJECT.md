# Project Management Guide

Comprehensive guide to managing Jira projects using Atlassian CLI (acli).

## Table of Contents
- [Overview](#overview)
- [Listing Projects](#listing-projects)
- [Viewing Project Details](#viewing-project-details)
- [Creating Projects](#creating-projects)
- [Updating Projects](#updating-projects)
- [Archiving Projects](#archiving-projects)
- [Restoring Projects](#restoring-projects)
- [Deleting Projects](#deleting-projects)
- [Project Templates](#project-templates)
- [Project Workflows](#project-workflows)

## Overview

Projects in Jira are collections of work items (issues) organized around a common goal. Projects provide:
- Centralized issue tracking
- Team collaboration spaces
- Workflow management
- Sprint planning (for Scrum projects)
- Kanban boards
- Reporting and metrics

All project operations use the `acli jira project` command group.

## Listing Projects

### List All Projects

**Basic list:**
```bash
acli jira project list
```

**Table output:**
```bash
acli jira project list --output table
```

**JSON output for parsing:**
```bash
acli jira project list --output json
```

**CSV output for spreadsheets:**
```bash
acli jira project list --output csv > projects.csv
```

### Filter Projects

**Filter by name:**
```bash
acli jira project list --output json | jq '.[] | select(.name | contains("Marketing"))'
```

**Filter by key:**
```bash
acli jira project list --output json | jq '.[] | select(.key | startswith("TEAM"))'
```

**Filter by type:**
```bash
# Software projects
acli jira project list --output json | jq '.[] | select(.projectTypeKey == "software")'

# Business projects
acli jira project list --output json | jq '.[] | select(.projectTypeKey == "business")'
```

### Count Projects

```bash
# Total projects
acli jira project list --output json | jq 'length'

# By type
acli jira project list --output json | jq 'group_by(.projectTypeKey) | .[] | {type: .[0].projectTypeKey, count: length}'
```

## Viewing Project Details

### View Single Project

**By key:**
```bash
acli jira project view --key "PROJ"
```

**JSON output:**
```bash
acli jira project view --key "PROJ" --output json
```

**Extract specific information:**
```bash
# Project name
acli jira project view --key "PROJ" --output json | jq -r '.name'

# Project lead
acli jira project view --key "PROJ" --output json | jq -r '.lead.displayName'

# Project description
acli jira project view --key "PROJ" --output json | jq -r '.description'

# Project URL
acli jira project view --key "PROJ" --output json | jq -r '.self'
```

### View Project Statistics

```bash
#!/bin/bash
# project-stats.sh <project-key>

PROJECT_KEY="$1"

echo "Project Statistics for $PROJECT_KEY"
echo "===================================="

# Total issues
TOTAL=$(acli jira workitem search --jql "project = $PROJECT_KEY" --output json | jq '.total')
echo "Total Issues: $TOTAL"

# Open issues
OPEN=$(acli jira workitem search --jql "project = $PROJECT_KEY AND status != Done" --output json | jq '.total')
echo "Open Issues: $OPEN"

# Closed issues
CLOSED=$(acli jira workitem search --jql "project = $PROJECT_KEY AND status = Done" --output json | jq '.total')
echo "Closed Issues: $CLOSED"

# By type
echo ""
echo "By Type:"
acli jira workitem search --jql "project = $PROJECT_KEY" --output json | \
  jq -r '.issues[] | .fields.issuetype.name' | \
  sort | uniq -c | sort -rn
```

## Creating Projects

### Basic Project Creation

**Minimum required fields:**
```bash
acli jira project create \
  --name "New Project" \
  --key "NEWP" \
  --type "software"
```

### Project Types

**Software project (Scrum/Kanban):**
```bash
acli jira project create \
  --name "Software Development" \
  --key "DEV" \
  --type "software" \
  --description "Software development project"
```

**Business project:**
```bash
acli jira project create \
  --name "Business Operations" \
  --key "OPS" \
  --type "business" \
  --description "Business and operations tracking"
```

**Service Desk project:**
```bash
acli jira project create \
  --name "IT Support" \
  --key "SUP" \
  --type "service_desk" \
  --description "IT support ticketing"
```

### With Additional Configuration

**Set project lead:**
```bash
acli jira project create \
  --name "Marketing Campaign" \
  --key "MKTG" \
  --type "business" \
  --lead "manager@example.com"
```

**With description:**
```bash
acli jira project create \
  --name "Product Development" \
  --key "PROD" \
  --type "software" \
  --description "Product development and feature tracking for our main application"
```

**With template:**
```bash
acli jira project create \
  --name "Scrum Project" \
  --key "SCRUM" \
  --type "software" \
  --template "com.pyxis.greenhopper.jira:gh-scrum-template"
```

### Interactive Project Creation

```bash
#!/bin/bash
# create-project.sh - Interactive project creation

echo "Create New Jira Project"
echo "======================="

read -p "Project name: " NAME
read -p "Project key (3-10 uppercase letters): " KEY
read -p "Project type (software/business/service_desk): " TYPE
read -p "Description: " DESCRIPTION
read -p "Project lead email (or press Enter to use yourself): " LEAD

CMD="acli jira project create --name \"$NAME\" --key \"$KEY\" --type \"$TYPE\""

if [ -n "$DESCRIPTION" ]; then
  CMD="$CMD --description \"$DESCRIPTION\""
fi

if [ -n "$LEAD" ]; then
  CMD="$CMD --lead \"$LEAD\""
else
  LEAD=$(acli jira auth status | grep Email | awk '{print $2}')
  CMD="$CMD --lead \"$LEAD\""
fi

echo ""
echo "Creating project with command:"
echo "$CMD"
echo ""

eval $CMD

if [ $? -eq 0 ]; then
  echo ""
  echo "Project created successfully!"
  echo "View at: https://$(acli jira auth status | grep Site | awk '{print $2}')/projects/$KEY"
fi
```

## Updating Projects

### Update Project Name

```bash
acli jira project update \
  --key "PROJ" \
  --name "Updated Project Name"
```

### Update Project Description

```bash
acli jira project update \
  --key "PROJ" \
  --description "Updated project description with more details"
```

### Change Project Lead

```bash
acli jira project update \
  --key "PROJ" \
  --lead "newlead@example.com"
```

### Multiple Updates

```bash
acli jira project update \
  --key "PROJ" \
  --name "New Name" \
  --description "New description" \
  --lead "newlead@example.com"
```

### Update Project URL

```bash
acli jira project update \
  --key "PROJ" \
  --url "https://company.com/project-info"
```

### Bulk Update Projects

```bash
#!/bin/bash
# bulk-update-projects.sh - Update multiple projects

PROJECTS=("PROJ1" "PROJ2" "PROJ3")
NEW_LEAD="teamlead@example.com"

for PROJECT in "${PROJECTS[@]}"; do
  echo "Updating $PROJECT..."
  acli jira project update --key "$PROJECT" --lead "$NEW_LEAD"
done

echo "All projects updated"
```

## Archiving Projects

### Archive Single Project

```bash
acli jira project archive --key "PROJ"
```

**Why archive?**
- Project is complete
- No longer actively used
- Want to preserve data but remove from active lists
- Reduce clutter in project lists

### Archive Multiple Projects

```bash
#!/bin/bash
# archive-old-projects.sh

OLD_PROJECTS=("OLD1" "OLD2" "OLD3")

for PROJECT in "${OLD_PROJECTS[@]}"; do
  echo "Archiving $PROJECT..."
  acli jira project archive --key "$PROJECT"
done

echo "All projects archived"
```

### Find Projects to Archive

```bash
#!/bin/bash
# find-inactive-projects.sh

echo "Projects with no activity in last 90 days:"
echo "==========================================="

acli jira project list --output json | jq -r '.[].key' | while read PROJECT; do
  RECENT=$(acli jira workitem search \
    --jql "project = $PROJECT AND updated >= -90d" \
    --output json | jq '.total')

  if [ "$RECENT" -eq 0 ]; then
    NAME=$(acli jira project view --key "$PROJECT" --output json | jq -r '.name')
    echo "- $PROJECT: $NAME (no updates in 90 days)"
  fi
done
```

## Restoring Projects

### Restore Archived Project

```bash
acli jira project restore --key "PROJ"
```

### Restore Multiple Projects

```bash
#!/bin/bash
# restore-projects.sh

PROJECTS=("PROJ1" "PROJ2" "PROJ3")

for PROJECT in "${PROJECTS[@]}"; do
  echo "Restoring $PROJECT..."
  acli jira project restore --key "$PROJECT"
done

echo "All projects restored"
```

### Verify Restoration

```bash
#!/bin/bash
# verify-restore.sh <project-key>

PROJECT_KEY="$1"

# Try to view project
if acli jira project view --key "$PROJECT_KEY" &> /dev/null; then
  echo "✓ Project $PROJECT_KEY is accessible"

  # Check if issues are accessible
  ISSUE_COUNT=$(acli jira workitem search --jql "project = $PROJECT_KEY" --output json | jq '.total')
  echo "✓ Found $ISSUE_COUNT issues in project"
else
  echo "✗ Project $PROJECT_KEY is not accessible"
fi
```

## Deleting Projects

### Delete Project

**⚠️ Warning: This is permanent and cannot be undone!**

```bash
acli jira project delete --key "PROJ"
```

### Safe Delete with Confirmation

```bash
#!/bin/bash
# safe-delete-project.sh <project-key>

PROJECT_KEY="$1"

if [ -z "$PROJECT_KEY" ]; then
  echo "Usage: $0 <project-key>"
  exit 1
fi

# Get project details
PROJECT_NAME=$(acli jira project view --key "$PROJECT_KEY" --output json | jq -r '.name')
ISSUE_COUNT=$(acli jira workitem search --jql "project = $PROJECT_KEY" --output json | jq '.total')

echo "⚠️  WARNING: About to delete project"
echo "=================================="
echo "Key: $PROJECT_KEY"
echo "Name: $PROJECT_NAME"
echo "Issues: $ISSUE_COUNT"
echo ""
echo "This action is PERMANENT and CANNOT be undone!"
echo "All issues, attachments, and history will be deleted."
echo ""

read -p "Type the project key to confirm deletion: " CONFIRM

if [ "$CONFIRM" == "$PROJECT_KEY" ]; then
  echo "Deleting project..."
  acli jira project delete --key "$PROJECT_KEY"

  if [ $? -eq 0 ]; then
    echo "✓ Project deleted successfully"
  else
    echo "✗ Deletion failed"
  fi
else
  echo "Deletion cancelled (confirmation didn't match)"
fi
```

### Export Before Delete

```bash
#!/bin/bash
# export-and-delete.sh <project-key>

PROJECT_KEY="$1"
EXPORT_DIR="./project-export-$(date +%Y%m%d)"

mkdir -p "$EXPORT_DIR"

echo "Exporting project $PROJECT_KEY..."

# Export project metadata
acli jira project view --key "$PROJECT_KEY" --output json > "$EXPORT_DIR/project.json"

# Export all issues
acli jira workitem search --jql "project = $PROJECT_KEY" --output json > "$EXPORT_DIR/issues.json"

# Export issue list as CSV
acli jira workitem search --jql "project = $PROJECT_KEY" --output csv > "$EXPORT_DIR/issues.csv"

echo "Export complete: $EXPORT_DIR"
echo ""

read -p "Proceed with deletion? (yes/no): " CONFIRM
if [ "$CONFIRM" == "yes" ]; then
  acli jira project delete --key "$PROJECT_KEY"
  echo "Project deleted. Export saved to: $EXPORT_DIR"
else
  echo "Deletion cancelled"
fi
```

## Project Templates

### Common Project Setups

**Sprint-based Scrum project:**
```bash
#!/bin/bash
# create-scrum-project.sh

PROJECT_KEY="$1"
PROJECT_NAME="$2"

acli jira project create \
  --name "$PROJECT_NAME" \
  --key "$PROJECT_KEY" \
  --type "software" \
  --description "Scrum project for $PROJECT_NAME"

# Create initial sprint structure
echo "Project created: $PROJECT_KEY"
echo "Configure sprints in the board settings"
```

**Kanban project:**
```bash
#!/bin/bash
# create-kanban-project.sh

PROJECT_KEY="$1"
PROJECT_NAME="$2"

acli jira project create \
  --name "$PROJECT_NAME" \
  --key "$PROJECT_KEY" \
  --type "software" \
  --description "Kanban board for $PROJECT_NAME"

echo "Kanban project created: $PROJECT_KEY"
```

**Bug tracking project:**
```bash
#!/bin/bash
# create-bug-project.sh

PROJECT_KEY="$1"
PROJECT_NAME="$2"

acli jira project create \
  --name "$PROJECT_NAME Bug Tracker" \
  --key "$PROJECT_KEY" \
  --type "software" \
  --description "Bug tracking for $PROJECT_NAME"

echo "Bug tracking project created: $PROJECT_KEY"
echo "Create initial bug: acli jira workitem create --project $PROJECT_KEY --type Bug --summary \"Sample bug\""
```

### Department Templates

**Engineering project:**
```bash
acli jira project create \
  --name "Engineering" \
  --key "ENG" \
  --type "software" \
  --description "Engineering team project for feature development and bug tracking"
```

**Marketing project:**
```bash
acli jira project create \
  --name "Marketing" \
  --key "MKTG" \
  --type "business" \
  --description "Marketing campaigns and content planning"
```

**Operations project:**
```bash
acli jira project create \
  --name "Operations" \
  --key "OPS" \
  --type "business" \
  --description "Operational tasks and process improvement"
```

## Project Workflows

### New Project Setup Workflow

```bash
#!/bin/bash
# setup-new-project.sh - Complete project setup

echo "New Project Setup Wizard"
echo "========================"

read -p "Project name: " NAME
read -p "Project key: " KEY
read -p "Project type (software/business): " TYPE
read -p "Team lead email: " LEAD

# 1. Create project
echo "Step 1/4: Creating project..."
acli jira project create \
  --name "$NAME" \
  --key "$KEY" \
  --type "$TYPE" \
  --lead "$LEAD" \
  --description "Project for $NAME"

if [ $? -ne 0 ]; then
  echo "Failed to create project"
  exit 1
fi

# 2. Create initial issues
echo "Step 2/4: Creating initial issues..."
acli jira workitem create \
  --project "$KEY" \
  --type "Task" \
  --summary "Set up project documentation" \
  --assignee "$LEAD"

acli jira workitem create \
  --project "$KEY" \
  --type "Task" \
  --summary "Configure project settings" \
  --assignee "$LEAD"

# 3. Create labels
echo "Step 3/4: Setting up labels..."
acli jira workitem create \
  --project "$KEY" \
  --type "Task" \
  --summary "Create project labels" \
  --label "setup" \
  --assignee "$LEAD"

# 4. Summary
echo "Step 4/4: Setup complete!"
echo ""
echo "Project: $NAME ($KEY)"
echo "Lead: $LEAD"
echo "URL: https://$(acli jira auth status | grep Site | awk '{print $2}')/projects/$KEY"
echo ""
echo "Next steps:"
echo "1. Configure board in web UI"
echo "2. Set up workflows"
echo "3. Configure permissions"
echo "4. Add team members"
```

### Project Migration Workflow

```bash
#!/bin/bash
# migrate-project.sh - Migrate issues between projects

SOURCE_PROJECT="$1"
TARGET_PROJECT="$2"

if [ -z "$SOURCE_PROJECT" ] || [ -z "$TARGET_PROJECT" ]; then
  echo "Usage: $0 <source-project> <target-project>"
  exit 1
fi

echo "Migrating issues from $SOURCE_PROJECT to $TARGET_PROJECT"

# Get all issues from source
ISSUES=$(acli jira workitem search \
  --jql "project = $SOURCE_PROJECT" \
  --output json | jq -r '.issues[].key')

COUNT=0
for ISSUE in $ISSUES; do
  echo "Migrating $ISSUE..."

  # Get issue details
  SUMMARY=$(acli jira workitem view --key "$ISSUE" --output json | jq -r '.fields.summary')
  DESCRIPTION=$(acli jira workitem view --key "$ISSUE" --output json | jq -r '.fields.description // empty')
  TYPE=$(acli jira workitem view --key "$ISSUE" --output json | jq -r '.fields.issuetype.name')

  # Create in target project
  acli jira workitem create \
    --project "$TARGET_PROJECT" \
    --type "$TYPE" \
    --summary "$SUMMARY" \
    --description "Migrated from $ISSUE: $DESCRIPTION"

  COUNT=$((COUNT + 1))
done

echo "Migrated $COUNT issues to $TARGET_PROJECT"
```

### Project Cleanup Workflow

```bash
#!/bin/bash
# cleanup-project.sh - Clean up old/completed issues

PROJECT_KEY="$1"

echo "Project Cleanup for $PROJECT_KEY"
echo "================================"

# Archive old completed issues
echo "Finding old completed issues..."
OLD_DONE=$(acli jira workitem search \
  --jql "project = $PROJECT_KEY AND status = Done AND resolved < -180d" \
  --output json | jq -r '.issues[].key' | tr '\n' ',')

if [ -n "$OLD_DONE" ]; then
  echo "Archiving ${OLD_DONE%,}..."
  acli jira workitem archive --key "${OLD_DONE%,}"
fi

# Report on stale issues
echo ""
echo "Stale issues (no updates in 90 days):"
acli jira workitem search \
  --jql "project = $PROJECT_KEY AND status != Done AND updated < -90d" \
  --output table

echo ""
echo "Cleanup complete"
```

## Quick Reference

### Common Commands

```bash
# List projects
acli jira project list

# View project
acli jira project view --key PROJ

# Create project
acli jira project create --name "Name" --key "KEY" --type "software"

# Update project
acli jira project update --key PROJ --name "New Name"

# Archive project
acli jira project archive --key PROJ

# Restore project
acli jira project restore --key PROJ

# Delete project (permanent!)
acli jira project delete --key PROJ
```

### Project Lifecycle

```
Create → Configure → Use → Archive → [Restore or Delete]
   ↓         ↓         ↓       ↓
 Update   Update   Update   Review
```

## Next Steps

- **Work Items**: See [WORKITEM.md](WORKITEM.md)
- **Sprints**: See [SPRINT.md](SPRINT.md)
- **Team Workflows**: See [TEAM.md](TEAM.md)
- **Solo Development**: See [SOLO-DEV.md](SOLO-DEV.md)
