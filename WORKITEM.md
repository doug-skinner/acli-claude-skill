# Work Item Management Guide

Comprehensive guide to managing Jira work items (issues) using Atlassian CLI (acli).

## Table of Contents
- [Overview](#overview)
- [Creating Work Items](#creating-work-items)
- [Viewing and Searching](#viewing-and-searching)
- [Editing Work Items](#editing-work-items)
- [Transitions and Workflows](#transitions-and-workflows)
- [Linking Work Items](#linking-work-items)
- [Comments](#comments)
- [Attachments](#attachments)
- [Watchers](#watchers)
- [Cloning Work Items](#cloning-work-items)
- [Archiving](#archiving)
- [Bulk Operations](#bulk-operations)
- [Advanced JQL](#advanced-jql)

## Overview

In acli, Jira issues are called "work items". Work items include:
- **Tasks** - General work to be done
- **Bugs** - Defects or issues to fix
- **Stories** - User stories (Agile)
- **Epics** - Large bodies of work
- **Subtasks** - Child tasks under a parent issue

All work item operations use the `acli jira workitem` command group.

## Creating Work Items

### Basic Creation

**Minimum required fields:**
```bash
acli jira workitem create \
  --summary "Fix login bug" \
  --project "PROJ" \
  --type "Bug"
```

**With additional fields:**
```bash
acli jira workitem create \
  --summary "Implement user authentication" \
  --project "PROJ" \
  --type "Story" \
  --description "Add OAuth2 authentication flow for users" \
  --priority "High" \
  --assignee "user@example.com"
```

### Issue Types

Common issue types and when to use them:

**Task:**
```bash
acli jira workitem create \
  --summary "Update API documentation" \
  --project "PROJ" \
  --type "Task" \
  --description "Update REST API docs with new endpoints"
```

**Bug:**
```bash
acli jira workitem create \
  --summary "Login form validation fails" \
  --project "PROJ" \
  --type "Bug" \
  --description "Email validation regex allows invalid addresses" \
  --priority "Critical"
```

**Story:**
```bash
acli jira workitem create \
  --summary "As a user, I want to reset my password" \
  --project "PROJ" \
  --type "Story" \
  --description "Users should be able to reset forgotten passwords via email" \
  --priority "Medium"
```

**Epic:**
```bash
acli jira workitem create \
  --summary "User Authentication System" \
  --project "PROJ" \
  --type "Epic" \
  --description "Complete authentication and authorization system for the application"
```

**Subtask:**
```bash
# First, get parent issue key
PARENT_KEY="PROJ-123"

acli jira workitem create \
  --summary "Write unit tests for authentication" \
  --project "PROJ" \
  --type "Subtask" \
  --parent "$PARENT_KEY" \
  --assignee "developer@example.com"
```

### With Labels and Components

**Add labels:**
```bash
acli jira workitem create \
  --summary "Implement dark mode" \
  --project "PROJ" \
  --type "Task" \
  --label "frontend" \
  --label "ui" \
  --label "enhancement"
```

**Add components:**
```bash
acli jira workitem create \
  --summary "API rate limiting" \
  --project "PROJ" \
  --type "Task" \
  --component "API" \
  --component "Backend"
```

### With Custom Fields

```bash
acli jira workitem create \
  --summary "Performance optimization" \
  --project "PROJ" \
  --type "Task" \
  --custom-field "customfield_10001=Sprint 5" \
  --custom-field "customfield_10002=High Impact"
```

### Interactive Creation

For more complex issues, use an interactive approach:

```bash
#!/bin/bash
# interactive-create.sh

echo "Create Jira Issue"
echo "=================="

read -p "Project key: " PROJECT
read -p "Issue type (Task/Bug/Story): " TYPE
read -p "Summary: " SUMMARY
read -p "Description: " DESCRIPTION
read -p "Priority (Low/Medium/High/Critical): " PRIORITY
read -p "Assignee email (or leave blank): " ASSIGNEE

CMD="acli jira workitem create --project \"$PROJECT\" --type \"$TYPE\" --summary \"$SUMMARY\""

if [ -n "$DESCRIPTION" ]; then
  CMD="$CMD --description \"$DESCRIPTION\""
fi

if [ -n "$PRIORITY" ]; then
  CMD="$CMD --priority \"$PRIORITY\""
fi

if [ -n "$ASSIGNEE" ]; then
  CMD="$CMD --assignee \"$ASSIGNEE\""
fi

eval $CMD
```

## Viewing and Searching

### View Single Issue

**Basic view:**
```bash
acli jira workitem view --key "PROJ-123"
```

**JSON output for parsing:**
```bash
acli jira workitem view --key "PROJ-123" --output json
```

**Extract specific fields:**
```bash
# Get summary
acli jira workitem view --key "PROJ-123" --output json | jq -r '.fields.summary'

# Get status
acli jira workitem view --key "PROJ-123" --output json | jq -r '.fields.status.name'

# Get assignee
acli jira workitem view --key "PROJ-123" --output json | jq -r '.fields.assignee.displayName'
```

### Search with JQL

**Basic searches:**
```bash
# All issues in a project
acli jira workitem search --jql "project = PROJ"

# Issues assigned to you
acli jira workitem search --jql "assignee = currentUser()"

# Open issues
acli jira workitem search --jql "project = PROJ AND status != Done"

# High priority bugs
acli jira workitem search --jql "project = PROJ AND type = Bug AND priority = High"
```

**Date-based searches:**
```bash
# Created this week
acli jira workitem search --jql "project = PROJ AND created >= -7d"

# Updated today
acli jira workitem search --jql "project = PROJ AND updated >= startOfDay()"

# Due this month
acli jira workitem search --jql "project = PROJ AND duedate >= startOfMonth() AND duedate <= endOfMonth()"
```

**Status searches:**
```bash
# In Progress
acli jira workitem search --jql "project = PROJ AND status = 'In Progress'"

# Not started
acli jira workitem search --jql "project = PROJ AND status = 'To Do'"

# Completed
acli jira workitem search --jql "project = PROJ AND status = Done"
```

**Complex queries:**
```bash
# Unassigned high priority issues
acli jira workitem search --jql "project = PROJ AND assignee is EMPTY AND priority = High"

# Recently updated bugs not done
acli jira workitem search --jql "project = PROJ AND type = Bug AND status != Done AND updated >= -3d ORDER BY priority DESC"

# My overdue issues
acli jira workitem search --jql "assignee = currentUser() AND duedate < now() AND status != Done"
```

**With output formatting:**
```bash
# Table format (human-readable)
acli jira workitem search --jql "project = PROJ" --output table

# JSON format (for parsing)
acli jira workitem search --jql "project = PROJ" --output json

# CSV format (for spreadsheets)
acli jira workitem search --jql "project = PROJ" --output csv > issues.csv
```

## Editing Work Items

### Update Summary

```bash
acli jira workitem edit \
  --key "PROJ-123" \
  --summary "Updated task summary"
```

### Update Description

```bash
acli jira workitem edit \
  --key "PROJ-123" \
  --description "Updated description with more details"
```

### Update Priority

```bash
acli jira workitem edit \
  --key "PROJ-123" \
  --priority "Critical"
```

### Update Labels

**Add labels:**
```bash
acli jira workitem edit \
  --key "PROJ-123" \
  --add-label "urgent" \
  --add-label "customer-facing"
```

**Remove labels:**
```bash
acli jira workitem edit \
  --key "PROJ-123" \
  --remove-label "old-label"
```

**Replace all labels:**
```bash
acli jira workitem edit \
  --key "PROJ-123" \
  --label "new-label1" \
  --label "new-label2"
```

### Update Components

```bash
acli jira workitem edit \
  --key "PROJ-123" \
  --component "Frontend" \
  --component "API"
```

### Update Custom Fields

```bash
acli jira workitem edit \
  --key "PROJ-123" \
  --custom-field "customfield_10001=New Value"
```

### Assign Work Item

**Assign to user:**
```bash
acli jira workitem assign \
  --key "PROJ-123" \
  --assignee "user@example.com"
```

**Assign to yourself:**
```bash
# Get your email from auth status
MY_EMAIL=$(acli jira auth status | grep "Email:" | awk '{print $2}')

acli jira workitem assign \
  --key "PROJ-123" \
  --assignee "$MY_EMAIL"
```

**Unassign:**
```bash
acli jira workitem assign \
  --key "PROJ-123" \
  --assignee "unassigned"
```

### Multiple Field Updates

```bash
# Update multiple fields at once
acli jira workitem edit \
  --key "PROJ-123" \
  --summary "New summary" \
  --description "New description" \
  --priority "High" \
  --label "updated" \
  --component "Backend"
```

## Transitions and Workflows

### View Available Transitions

```bash
# See what status transitions are available
acli jira workitem transitions --key "PROJ-123"

# Output might show:
# Available transitions:
# - In Progress (ID: 11)
# - Done (ID: 31)
# - Won't Do (ID: 41)
```

### Transition Work Item

**Move to In Progress:**
```bash
acli jira workitem transition \
  --key "PROJ-123" \
  --status "In Progress"
```

**Move to Done:**
```bash
acli jira workitem transition \
  --key "PROJ-123" \
  --status "Done"
```

**With comment:**
```bash
acli jira workitem transition \
  --key "PROJ-123" \
  --status "Done" \
  --comment "Completed and tested"
```

### Common Workflow Patterns

**Start working on issue:**
```bash
#!/bin/bash
# start-work.sh <issue-key>

ISSUE_KEY="$1"
MY_EMAIL=$(acli jira auth status | grep "Email:" | awk '{print $2}')

# Assign to self
acli jira workitem assign --key "$ISSUE_KEY" --assignee "$MY_EMAIL"

# Move to In Progress
acli jira workitem transition --key "$ISSUE_KEY" --status "In Progress"

echo "Started work on $ISSUE_KEY"
```

**Complete issue:**
```bash
#!/bin/bash
# complete-work.sh <issue-key> <comment>

ISSUE_KEY="$1"
COMMENT="${2:-Completed}"

# Add completion comment
acli jira workitem comment --key "$ISSUE_KEY" --body "$COMMENT"

# Move to Done
acli jira workitem transition --key "$ISSUE_KEY" --status "Done"

echo "Completed $ISSUE_KEY"
```

## Linking Work Items

### Types of Links

Common link types:
- **Blocks** - This issue blocks another issue
- **Is Blocked By** - This issue is blocked by another
- **Relates To** - General relationship
- **Duplicates** - This issue duplicates another
- **Clones** - This issue clones another
- **Causes** - This issue causes another

### Create Link

**Basic link:**
```bash
acli jira workitem link \
  --inward "PROJ-123" \
  --outward "PROJ-456" \
  --type "blocks"

# PROJ-123 blocks PROJ-456
```

**With different link types:**
```bash
# This issue relates to another
acli jira workitem link \
  --inward "PROJ-123" \
  --outward "PROJ-789" \
  --type "relates to"

# This issue is blocked by another
acli jira workitem link \
  --inward "PROJ-123" \
  --outward "PROJ-456" \
  --type "is blocked by"

# This issue duplicates another
acli jira workitem link \
  --inward "PROJ-999" \
  --outward "PROJ-123" \
  --type "duplicates"
```

### Link to Epic

```bash
# Link story to epic
acli jira workitem link \
  --inward "PROJ-124" \
  --outward "PROJ-100" \
  --type "epic"
```

### View Links

```bash
# View issue with links
acli jira workitem view --key "PROJ-123" --output json | jq '.fields.issuelinks'
```

## Comments

### Add Comment

**Simple comment:**
```bash
acli jira workitem comment \
  --key "PROJ-123" \
  --body "This is a comment"
```

**Multi-line comment:**
```bash
acli jira workitem comment \
  --key "PROJ-123" \
  --body "This is a longer comment.

It has multiple lines.
- Point 1
- Point 2"
```

**Comment with mention:**
```bash
acli jira workitem comment \
  --key "PROJ-123" \
  --body "[~user@example.com] Please review this issue"
```

### View Comments

```bash
# View issue with comments
acli jira workitem view --key "PROJ-123" --output json | jq '.fields.comment.comments[] | {author: .author.displayName, body: .body, created: .created}'
```

### Update Comment

```bash
# Get comment ID first
COMMENT_ID=$(acli jira workitem view --key "PROJ-123" --output json | jq -r '.fields.comment.comments[0].id')

# Update comment
acli jira workitem comment update \
  --key "PROJ-123" \
  --comment-id "$COMMENT_ID" \
  --body "Updated comment text"
```

### Delete Comment

```bash
acli jira workitem comment delete \
  --key "PROJ-123" \
  --comment-id "$COMMENT_ID"
```

## Attachments

### Add Attachment

**Single file:**
```bash
acli jira workitem attachment \
  --key "PROJ-123" \
  --file "/path/to/document.pdf"
```

**Multiple files:**
```bash
acli jira workitem attachment \
  --key "PROJ-123" \
  --file "/path/to/screenshot.png" \
  --file "/path/to/logs.txt" \
  --file "/path/to/data.csv"
```

### List Attachments

```bash
# View issue with attachments
acli jira workitem view --key "PROJ-123" --output json | jq '.fields.attachment[] | {filename: .filename, size: .size, created: .created}'
```

### Download Attachment

```bash
# Get attachment URL
ATTACH_URL=$(acli jira workitem view --key "PROJ-123" --output json | jq -r '.fields.attachment[0].content')

# Download with curl
curl -O -J "$ATTACH_URL" -H "Authorization: Bearer $JIRA_API_TOKEN"
```

### Delete Attachment

```bash
# Get attachment ID
ATTACH_ID=$(acli jira workitem view --key "PROJ-123" --output json | jq -r '.fields.attachment[0].id')

# Delete attachment
acli jira workitem attachment delete \
  --key "PROJ-123" \
  --attachment-id "$ATTACH_ID"
```

## Watchers

### Add Watcher

**Add yourself:**
```bash
acli jira workitem watcher add \
  --key "PROJ-123" \
  --watcher "$(acli jira auth status | grep Email | awk '{print $2}')"
```

**Add another user:**
```bash
acli jira workitem watcher add \
  --key "PROJ-123" \
  --watcher "user@example.com"
```

### Remove Watcher

```bash
acli jira workitem watcher remove \
  --key "PROJ-123" \
  --watcher "user@example.com"
```

### List Watchers

```bash
acli jira workitem view --key "PROJ-123" --output json | jq '.fields.watches'
```

## Cloning Work Items

### Clone Single Issue

**Basic clone:**
```bash
acli jira workitem clone --key "PROJ-123"

# Creates a new issue with:
# - Same summary (prefixed with "Copy of")
# - Same description
# - Same project
# - Same type
# - Empty assignee
```

**Clone with customization:**
```bash
# Clone and immediately edit
NEW_KEY=$(acli jira workitem clone --key "PROJ-123" --output json | jq -r '.key')

acli jira workitem edit \
  --key "$NEW_KEY" \
  --summary "Cloned task with new summary" \
  --assignee "newuser@example.com"
```

### Clone Multiple Issues

```bash
#!/bin/bash
# clone-issues.sh

ISSUES=("PROJ-123" "PROJ-124" "PROJ-125")

for ISSUE in "${ISSUES[@]}"; do
  echo "Cloning $ISSUE..."
  acli jira workitem clone --key "$ISSUE"
done
```

## Archiving

### Archive Work Item

**Archive single issue:**
```bash
acli jira workitem archive --key "PROJ-123"
```

**Archive multiple issues:**
```bash
acli jira workitem archive --key "PROJ-123,PROJ-124,PROJ-125"
```

### Unarchive Work Item

**Unarchive single issue:**
```bash
acli jira workitem unarchive --key "PROJ-123"
```

**Unarchive multiple issues:**
```bash
acli jira workitem unarchive --key "PROJ-123,PROJ-124,PROJ-125"
```

### View Archived Issues

```bash
# Search for archived issues
acli jira workitem search --jql "project = PROJ AND archived = true"
```

### Bulk Archive Old Issues

```bash
#!/bin/bash
# archive-old-issues.sh

# Find issues completed more than 90 days ago
OLD_ISSUES=$(acli jira workitem search \
  --jql "project = PROJ AND status = Done AND resolved < -90d" \
  --output json | jq -r '.issues[].key' | tr '\n' ',')

if [ -n "$OLD_ISSUES" ]; then
  echo "Archiving: $OLD_ISSUES"
  acli jira workitem archive --key "${OLD_ISSUES%,}"
else
  echo "No issues to archive"
fi
```

## Bulk Operations

### Bulk Create

**Create from CSV file:**
```csv
# issues.csv
summary,type,priority,assignee
"Fix login bug","Bug","High","dev@example.com"
"Update docs","Task","Medium","doc@example.com"
"Add feature X","Story","High","dev@example.com"
```

```bash
acli jira workitem create-bulk --file issues.csv --project "PROJ"
```

**Preview before creating:**
```bash
acli jira workitem create-bulk --file issues.csv --project "PROJ" --preview
```

### Bulk Edit

**Edit multiple issues:**
```bash
# Update label on multiple issues
acli jira workitem edit \
  --key "PROJ-123,PROJ-124,PROJ-125" \
  --add-label "sprint-5"

# Update priority on multiple issues
acli jira workitem edit \
  --key "PROJ-123,PROJ-124,PROJ-125" \
  --priority "High"
```

**Bulk edit from search:**
```bash
#!/bin/bash
# bulk-edit-from-search.sh

# Find all unassigned high priority issues
ISSUES=$(acli jira workitem search \
  --jql "project = PROJ AND assignee is EMPTY AND priority = High" \
  --output json | jq -r '.issues[].key' | tr '\n' ',')

# Assign them all to a user
if [ -n "$ISSUES" ]; then
  acli jira workitem assign --key "${ISSUES%,}" --assignee "user@example.com"
fi
```

### Bulk Assign

```bash
# Assign multiple issues to one person
acli jira workitem assign \
  --key "PROJ-123,PROJ-124,PROJ-125" \
  --assignee "developer@example.com"
```

### Bulk Transition

```bash
#!/bin/bash
# bulk-transition.sh

# Move all "To Do" issues to "In Progress" for sprint start
ISSUES=$(acli jira workitem search \
  --jql "project = PROJ AND status = 'To Do' AND sprint = 5" \
  --output json | jq -r '.issues[].key')

for ISSUE in $ISSUES; do
  echo "Moving $ISSUE to In Progress..."
  acli jira workitem transition --key "$ISSUE" --status "In Progress"
done
```

### Bulk Delete

**Delete multiple issues:**
```bash
acli jira workitem delete --key "PROJ-123,PROJ-124,PROJ-125"
```

**With confirmation:**
```bash
#!/bin/bash
# safe-bulk-delete.sh

ISSUES=("PROJ-123" "PROJ-124" "PROJ-125")

echo "About to delete ${#ISSUES[@]} issues:"
for ISSUE in "${ISSUES[@]}"; do
  SUMMARY=$(acli jira workitem view --key "$ISSUE" --output json | jq -r '.fields.summary')
  echo "  - $ISSUE: $SUMMARY"
done

read -p "Proceed with deletion? (yes/no): " CONFIRM
if [ "$CONFIRM" == "yes" ]; then
  acli jira workitem delete --key "$(IFS=,; echo "${ISSUES[*]}")"
  echo "Deleted"
else
  echo "Cancelled"
fi
```

## Advanced JQL

### JQL Functions

**Date functions:**
```bash
# Start of day
acli jira workitem search --jql "created >= startOfDay()"

# Start of week
acli jira workitem search --jql "created >= startOfWeek()"

# Start of month
acli jira workitem search --jql "created >= startOfMonth()"

# Start of year
acli jira workitem search --jql "created >= startOfYear()"

# Relative dates
acli jira workitem search --jql "created >= -7d"  # Last 7 days
acli jira workitem search --jql "duedate <= 7d"   # Due in next 7 days
```

**User functions:**
```bash
# Current user
acli jira workitem search --jql "assignee = currentUser()"

# Members of group
acli jira workitem search --jql "assignee in membersOf('developers')"
```

**Advanced filters:**
```bash
# Issues mentioned in
acli jira workitem search --jql "issue in watchedIssues()"

# Recently viewed
acli jira workitem search --jql "issue in recentlyViewedIssues()"

# Linked issues
acli jira workitem search --jql "issue in linkedIssues('PROJ-123')"
```

### Complex Queries

**Sprint reports:**
```bash
# Current sprint incomplete work
acli jira workitem search --jql "sprint in openSprints() AND status != Done AND project = PROJ"

# Previous sprint completion
acli jira workitem search --jql "sprint = 4 AND status = Done AND project = PROJ"
```

**Team queries:**
```bash
# Team's work this sprint
acli jira workitem search --jql "sprint = 5 AND assignee in membersOf('backend-team') AND project = PROJ"

# Unassigned work
acli jira workitem search --jql "project = PROJ AND assignee is EMPTY AND status != Done"
```

**Technical debt tracking:**
```bash
# Issues with tech debt label older than 3 months
acli jira workitem search --jql "labels = tech-debt AND created < -90d AND status != Done"
```

**Bug tracking:**
```bash
# Critical bugs not assigned
acli jira workitem search --jql "type = Bug AND priority = Critical AND assignee is EMPTY"

# Bugs created this week
acli jira workitem search --jql "type = Bug AND created >= startOfWeek()"

# Old open bugs
acli jira workitem search --jql "type = Bug AND created < -180d AND status != Done"
```

### JQL with Sorting

```bash
# Sort by priority descending
acli jira workitem search --jql "project = PROJ ORDER BY priority DESC"

# Sort by created date
acli jira workitem search --jql "project = PROJ ORDER BY created ASC"

# Multiple sort fields
acli jira workitem search --jql "project = PROJ ORDER BY priority DESC, created ASC"
```

### Saved Searches

```bash
#!/bin/bash
# saved-searches.sh

# My active work
my_work() {
  acli jira workitem search --jql "assignee = currentUser() AND status in ('To Do', 'In Progress')"
}

# High priority unassigned
hot_issues() {
  acli jira workitem search --jql "project = PROJ AND priority = High AND assignee is EMPTY"
}

# Recently updated
recent() {
  acli jira workitem search --jql "project = PROJ AND updated >= -3d ORDER BY updated DESC"
}

# Call functions
case "$1" in
  mine) my_work ;;
  hot) hot_issues ;;
  recent) recent ;;
  *) echo "Usage: $0 {mine|hot|recent}" ;;
esac
```

## Quick Reference

### Common Commands

```bash
# Create
acli jira workitem create --summary "Title" --project PROJ --type Task

# View
acli jira workitem view --key PROJ-123

# Search
acli jira workitem search --jql "project = PROJ"

# Edit
acli jira workitem edit --key PROJ-123 --summary "New title"

# Assign
acli jira workitem assign --key PROJ-123 --assignee user@example.com

# Transition
acli jira workitem transition --key PROJ-123 --status Done

# Comment
acli jira workitem comment --key PROJ-123 --body "Comment text"

# Link
acli jira workitem link --inward PROJ-123 --outward PROJ-456 --type blocks

# Clone
acli jira workitem clone --key PROJ-123

# Delete
acli jira workitem delete --key PROJ-123
```

## Next Steps

- **Project Management**: See [PROJECT.md](PROJECT.md)
- **Sprint Operations**: See [SPRINT.md](SPRINT.md)
- **Team Workflows**: See [TEAM.md](TEAM.md)
- **Solo Development**: See [SOLO-DEV.md](SOLO-DEV.md)
