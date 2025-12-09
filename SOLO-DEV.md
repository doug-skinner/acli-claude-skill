# Solo Developer Workflows

Optimized workflows and patterns for solo developers using Atlassian CLI (acli) for personal project management.

## Table of Contents
- [Quick Start for Solo Projects](#quick-start-for-solo-projects)
- [Efficient Issue Management](#efficient-issue-management)
- [Personal Task Organization](#personal-task-organization)
- [Solo Sprint Workflows](#solo-sprint-workflows)
- [Personal Automation](#personal-automation)
- [Time Management](#time-management)
- [Common Solo Workflows](#common-solo-workflows)

## Quick Start for Solo Projects

### Initialize Personal Project

```bash
#!/bin/bash
# init-personal-project.sh - Quick project initialization

PROJECT_NAME="$1"
PROJECT_KEY="$2"

if [ -z "$PROJECT_NAME" ] || [ -z "$PROJECT_KEY" ]; then
  echo "Usage: $0 <project-name> <project-key>"
  exit 1
fi

echo "Initializing personal project: $PROJECT_NAME"

# 1. Create project
acli jira project create \
  --name "$PROJECT_NAME" \
  --key "$PROJECT_KEY" \
  --type "software" \
  --description "Personal project for $PROJECT_NAME"

echo "✓ Project created: $PROJECT_KEY"

# 2. Create initial issues
MY_EMAIL=$(acli jira auth status | grep Email | awk '{print $2}')

acli jira workitem create \
  --project "$PROJECT_KEY" \
  --type "Task" \
  --summary "Set up project structure" \
  --assignee "$MY_EMAIL"

acli jira workitem create \
  --project "$PROJECT_KEY" \
  --type "Task" \
  --summary "Initialize development environment" \
  --assignee "$MY_EMAIL"

acli jira workitem create \
  --project "$PROJECT_KEY" \
  --type "Task" \
  --summary "Create README and documentation" \
  --assignee "$MY_EMAIL"

echo "✓ Initial issues created"
echo ""
echo "Next steps:"
echo "  1. View issues: acli jira workitem search --jql \"project = $PROJECT_KEY\""
echo "  2. Start working: acli jira workitem transition --key $PROJECT_KEY-1 --status 'In Progress'"
```

### Personal Project Template

```bash
#!/bin/bash
# personal-project-template.sh

read -p "Project name: " NAME
read -p "Project key (3-10 uppercase): " KEY

echo "Creating project: $NAME ($KEY)"

# Create project
acli jira project create \
  --name "$NAME" \
  --key "$KEY" \
  --type "software" \
  --description "Personal project: $NAME"

MY_EMAIL=$(acli jira auth status | grep Email | awk '{print $2}')

# Create common labels
LABELS=("bug" "enhancement" "documentation" "high-priority" "low-priority" "quick-win")

# Create initial epics
acli jira workitem create \
  --project "$KEY" \
  --type "Epic" \
  --summary "Project Setup" \
  --assignee "$MY_EMAIL"

acli jira workitem create \
  --project "$KEY" \
  --type "Epic" \
  --summary "Core Features" \
  --assignee "$MY_EMAIL"

acli jira workitem create \
  --project "$KEY" \
  --type "Epic" \
  --summary "Documentation" \
  --assignee "$MY_EMAIL"

echo "✓ Project $KEY set up successfully!"
echo "URL: https://$(acli jira auth status | grep Site | awk '{print $2}')/projects/$KEY"
```

## Efficient Issue Management

### Use Issues as Personal TODO List

```bash
#!/bin/bash
# my-todo.sh - Personal TODO list management

PROJECT_KEY="${1:-PROJ}"

# Quick add
todo_add() {
  SUMMARY="$1"
  PRIORITY="${2:-Medium}"

  MY_EMAIL=$(acli jira auth status | grep Email | awk '{print $2}')

  acli jira workitem create \
    --project "$PROJECT_KEY" \
    --type "Task" \
    --summary "$SUMMARY" \
    --priority "$PRIORITY" \
    --assignee "$MY_EMAIL" \
    --label "todo"
}

# View TODO list
todo_list() {
  acli jira workitem search \
    --jql "project = $PROJECT_KEY AND assignee = currentUser() AND status != Done ORDER BY priority DESC, created ASC" \
    --output table
}

# Complete TODO
todo_done() {
  ISSUE_KEY="$1"
  acli jira workitem transition --key "$ISSUE_KEY" --status "Done"
  acli jira workitem comment --key "$ISSUE_KEY" --body "Completed on $(date +%Y-%m-%d)"
}

# Show only today's focus
todo_today() {
  echo "Today's Focus:"
  acli jira workitem search \
    --jql "project = $PROJECT_KEY AND assignee = currentUser() AND status = 'In Progress'" \
    --output table
}

# Quick commands
case "$2" in
  add) todo_add "$3" "$4" ;;
  list) todo_list ;;
  done) todo_done "$3" ;;
  today) todo_today ;;
  *)
    echo "Usage: $0 <project-key> {add|list|done|today}"
    echo "  add <summary> [priority]  - Add new TODO"
    echo "  list                      - List all TODOs"
    echo "  done <issue-key>          - Mark TODO as done"
    echo "  today                     - Show today's focus"
    ;;
esac
```

### Quick Issue Creation

```bash
# Quick issue creation aliases
alias jira-bug='f() { acli jira workitem create --project PROJ --type Bug --summary "$1" --assignee $(acli jira auth status | grep Email | awk "{print \$2}"); }; f'

alias jira-task='f() { acli jira workitem create --project PROJ --type Task --summary "$1" --assignee $(acli jira auth status | grep Email | awk "{print \$2}"); }; f'

alias jira-idea='f() { acli jira workitem create --project PROJ --type Task --summary "$1" --label "idea" --priority Low --assignee $(acli jira auth status | grep Email | awk "{print \$2}"); }; f'

# Usage:
# jira-bug "Fix null pointer in login"
# jira-task "Add dark mode support"
# jira-idea "Consider using GraphQL"
```

### Issue Prioritization

```bash
#!/bin/bash
# prioritize.sh - Prioritize personal backlog

PROJECT_KEY="$1"

echo "Personal Backlog Prioritization"
echo "==============================="

# Show all open issues
acli jira workitem search \
  --jql "project = $PROJECT_KEY AND assignee = currentUser() AND status != Done ORDER BY created DESC" \
  --output table

echo ""
read -p "Enter issue key to prioritize: " ISSUE_KEY

echo "Priority levels: Critical, High, Medium, Low"
read -p "New priority: " PRIORITY

acli jira workitem edit --key "$ISSUE_KEY" --priority "$PRIORITY"

echo "✓ Priority updated"

# Show updated view
echo ""
echo "Updated priorities:"
acli jira workitem search \
  --jql "project = $PROJECT_KEY AND assignee = currentUser() AND status != Done ORDER BY priority DESC" \
  --output table
```

## Personal Task Organization

### Label System for Solo Projects

```bash
#!/bin/bash
# setup-labels.sh - Set up personal label system

PROJECT_KEY="$1"

echo "Setting up personal label system for $PROJECT_KEY"

# Note: Jira labels are created when first used
# This script creates issues with labels to establish them

MY_EMAIL=$(acli jira auth status | grep Email | awk '{print $2}')

# Create label guide issue
acli jira workitem create \
  --project "$PROJECT_KEY" \
  --type "Task" \
  --summary "Label System Guide" \
  --description "Personal label system:

**Priority Labels:**
- high-priority: Must do soon
- low-priority: Nice to have
- quick-win: Easy task, quick completion

**Type Labels:**
- bug: Something broken
- enhancement: New feature
- refactor: Code improvement
- docs: Documentation
- idea: Future consideration

**Status Labels:**
- blocked: Waiting on something
- in-review: Needs self-review
- ready: Ready to start" \
  --assignee "$MY_EMAIL" \
  --label "docs"

echo "✓ Label system initialized"
```

### Personal Kanban Board

```bash
#!/bin/bash
# personal-kanban.sh - View personal Kanban board

PROJECT_KEY="$1"

echo "Personal Kanban Board"
echo "===================="
echo ""

# Backlog
echo "📋 BACKLOG (To Do):"
TODO_COUNT=$(acli jira workitem search \
  --jql "project = $PROJECT_KEY AND assignee = currentUser() AND status = 'To Do'" \
  --output json | jq '.total')
echo "  Count: $TODO_COUNT"
if [ "$TODO_COUNT" -gt 0 ]; then
  acli jira workitem search \
    --jql "project = $PROJECT_KEY AND assignee = currentUser() AND status = 'To Do' ORDER BY priority DESC" \
    --output json | jq -r '.issues[] | "  - \(.key): \(.fields.summary) [\(.fields.priority.name)]"'
fi
echo ""

# In Progress (limit WIP)
echo "🔄 IN PROGRESS:"
IN_PROGRESS=$(acli jira workitem search \
  --jql "project = $PROJECT_KEY AND assignee = currentUser() AND status = 'In Progress'" \
  --output json)
IN_PROGRESS_COUNT=$(echo "$IN_PROGRESS" | jq '.total')
echo "  Count: $IN_PROGRESS_COUNT"
if [ "$IN_PROGRESS_COUNT" -gt 3 ]; then
  echo "  ⚠️  WIP limit exceeded! Focus on completing current work."
fi
if [ "$IN_PROGRESS_COUNT" -gt 0 ]; then
  echo "$IN_PROGRESS" | jq -r '.issues[] | "  - \(.key): \(.fields.summary)"'
fi
echo ""

# Done (last 7 days)
echo "✅ DONE (last 7 days):"
DONE_COUNT=$(acli jira workitem search \
  --jql "project = $PROJECT_KEY AND assignee = currentUser() AND status = Done AND resolved >= -7d" \
  --output json | jq '.total')
echo "  Count: $DONE_COUNT"
if [ "$DONE_COUNT" -gt 0 ]; then
  acli jira workitem search \
    --jql "project = $PROJECT_KEY AND assignee = currentUser() AND status = Done AND resolved >= -7d ORDER BY resolved DESC" \
    --output json | jq -r '.issues[] | "  - \(.key): \(.fields.summary)"'
fi
```

### Milestone Tracking

```bash
#!/bin/bash
# milestone-tracker.sh - Personal milestone tracking

PROJECT_KEY="$1"

echo "Personal Milestones"
echo "=================="
echo ""

# Current milestone
echo "Current Milestone Issues:"
acli jira workitem search \
  --jql "project = $PROJECT_KEY AND fixVersion in unreleasedVersions() ORDER BY priority DESC" \
  --output table
echo ""

# Progress
TOTAL=$(acli jira workitem search \
  --jql "project = $PROJECT_KEY AND fixVersion in unreleasedVersions()" \
  --output json | jq '.total')

DONE=$(acli jira workitem search \
  --jql "project = $PROJECT_KEY AND fixVersion in unreleasedVersions() AND status = Done" \
  --output json | jq '.total')

if [ "$TOTAL" -gt 0 ]; then
  PERCENT=$(echo "scale=0; ($DONE * 100) / $TOTAL" | bc)
  echo "Progress: $DONE/$TOTAL ($PERCENT%)"
fi
```

## Solo Sprint Workflows

### Personal Sprint Planning

```bash
#!/bin/bash
# personal-sprint.sh - Plan personal sprint

PROJECT_KEY="$1"
SPRINT_NAME="${2:-Sprint $(date +%Y-%m-%d)}"
DURATION="${3:-7}"  # days

echo "Personal Sprint Planning"
echo "======================="
echo "Sprint: $SPRINT_NAME"
echo "Duration: $DURATION days"
echo "End date: $(date -d "+$DURATION days" +%Y-%m-%d)"
echo ""

# Review capacity
echo "Weekly capacity check:"
read -p "How many hours can you work this sprint? " HOURS
ISSUES_PER_HOUR=0.25  # Adjust based on your velocity
CAPACITY=$(echo "scale=0; $HOURS * $ISSUES_PER_HOUR" | bc)
echo "Estimated capacity: ~$CAPACITY issues"
echo ""

# Select issues
echo "High priority candidates:"
acli jira workitem search \
  --jql "project = $PROJECT_KEY AND assignee = currentUser() AND status = 'To Do' AND priority in (High, Critical) ORDER BY priority DESC" \
  --output table

echo ""
read -p "Enter issue keys for sprint (space-separated): " ISSUES

# Tag issues
for ISSUE in $ISSUES; do
  acli jira workitem edit --key "$ISSUE" --label "$SPRINT_NAME"
  acli jira workitem edit --key "$ISSUE" --label "current-sprint"
done

echo ""
echo "✓ Sprint planned with $(echo $ISSUES | wc -w) issues"
echo "Start working: acli jira workitem transition --key <issue> --status 'In Progress'"
```

### Daily Personal Standup

```bash
#!/bin/bash
# daily-standup.sh - Personal daily standup

PROJECT_KEY="$1"

echo "=== Personal Daily Standup ==="
echo "Date: $(date +%Y-%m-%d)"
echo ""

# Yesterday
echo "✅ Completed Yesterday:"
YESTERDAY=$(acli jira workitem search \
  --jql "project = $PROJECT_KEY AND assignee = currentUser() AND status changed to Done after -1d" \
  --output json)

YESTERDAY_COUNT=$(echo "$YESTERDAY" | jq '.total')
if [ "$YESTERDAY_COUNT" -gt 0 ]; then
  echo "$YESTERDAY" | jq -r '.issues[] | "  - \(.key): \(.fields.summary)"'
else
  echo "  - No completions"
fi
echo ""

# Today
echo "🔄 Working On Today:"
TODAY=$(acli jira workitem search \
  --jql "project = $PROJECT_KEY AND assignee = currentUser() AND status = 'In Progress'" \
  --output json)

TODAY_COUNT=$(echo "$TODAY" | jq '.total')
if [ "$TODAY_COUNT" -gt 0 ]; then
  echo "$TODAY" | jq -r '.issues[] | "  - \(.key): \(.fields.summary)"'
  if [ "$TODAY_COUNT" -gt 2 ]; then
    echo ""
    echo "  ⚠️  Consider focusing on fewer items"
  fi
else
  echo "  - Nothing in progress. Start something!"
  # Show top priority item
  TOP=$(acli jira workitem search \
    --jql "project = $PROJECT_KEY AND assignee = currentUser() AND status = 'To Do' ORDER BY priority DESC" \
    --output json | jq -r '.issues[0] | "  Suggestion: \(.key): \(.fields.summary)"')
  echo "$TOP"
fi
echo ""

# Blockers
echo "🚫 Blockers:"
BLOCKED=$(acli jira workitem search \
  --jql "project = $PROJECT_KEY AND assignee = currentUser() AND status = Blocked" \
  --output json | jq '.total')

if [ "$BLOCKED" -gt 0 ]; then
  acli jira workitem search \
    --jql "project = $PROJECT_KEY AND assignee = currentUser() AND status = Blocked" \
    --output json | jq -r '.issues[] | "  - \(.key): \(.fields.summary)"'
else
  echo "  - None"
fi
```

### End of Week Review

```bash
#!/bin/bash
# weekly-review.sh - End of week review

PROJECT_KEY="$1"

echo "=== Weekly Review ==="
echo "Week ending: $(date +%Y-%m-%d)"
echo ""

# Completed this week
echo "✅ Completed This Week:"
COMPLETED=$(acli jira workitem search \
  --jql "project = $PROJECT_KEY AND assignee = currentUser() AND status = Done AND resolved >= -7d ORDER BY resolved DESC" \
  --output json)

COMPLETED_COUNT=$(echo "$COMPLETED" | jq '.total')
echo "Total: $COMPLETED_COUNT issues"
echo "$COMPLETED" | jq -r '.issues[] | "  - \(.key): \(.fields.summary)"'
echo ""

# Time spent
echo "📊 Weekly Velocity: $COMPLETED_COUNT issues"
echo ""

# Still open
OPEN=$(acli jira workitem search \
  --jql "project = $PROJECT_KEY AND assignee = currentUser() AND status != Done" \
  --output json | jq '.total')
echo "📋 Still Open: $OPEN issues"
echo ""

# Next week preview
echo "🎯 High Priority for Next Week:"
acli jira workitem search \
  --jql "project = $PROJECT_KEY AND assignee = currentUser() AND status = 'To Do' AND priority in (High, Critical) ORDER BY priority DESC" \
  --output table
```

## Personal Automation

### Morning Routine

```bash
#!/bin/bash
# morning-routine.sh - Start your day

PROJECT_KEY="$1"

echo "🌅 Good Morning!"
echo "==============="
echo ""

# Today's date
echo "📅 $(date '+%A, %B %d, %Y')"
echo ""

# Your current work
echo "🔄 Currently Working On:"
IN_PROGRESS=$(acli jira workitem search \
  --jql "project = $PROJECT_KEY AND assignee = currentUser() AND status = 'In Progress'" \
  --output json)

IN_PROGRESS_COUNT=$(echo "$IN_PROGRESS" | jq '.total')
if [ "$IN_PROGRESS_COUNT" -gt 0 ]; then
  echo "$IN_PROGRESS" | jq -r '.issues[] | "  \(.key): \(.fields.summary)"'
else
  echo "  Nothing in progress"
  echo ""
  echo "Top priority to start:"
  acli jira workitem search \
    --jql "project = $PROJECT_KEY AND assignee = currentUser() AND status = 'To Do' ORDER BY priority DESC" \
    --output json | jq -r '.issues[0] | "  \(.key): \(.fields.summary) [\(.fields.priority.name) priority]"'
fi
echo ""

# Due today
DUE_TODAY=$(acli jira workitem search \
  --jql "project = $PROJECT_KEY AND assignee = currentUser() AND due = 0" \
  --output json | jq '.total')

if [ "$DUE_TODAY" -gt 0 ]; then
  echo "⏰ Due Today:"
  acli jira workitem search \
    --jql "project = $PROJECT_KEY AND assignee = currentUser() AND due = 0" \
    --output table
  echo ""
fi

# Quick stats
TOTAL_OPEN=$(acli jira workitem search \
  --jql "project = $PROJECT_KEY AND assignee = currentUser() AND status != Done" \
  --output json | jq '.total')

echo "📊 Quick Stats:"
echo "  Total open issues: $TOTAL_OPEN"
echo "  In progress: $IN_PROGRESS_COUNT"
echo ""

echo "Have a productive day! 🚀"
```

### Evening Wrap-up

```bash
#!/bin/bash
# evening-wrapup.sh - End your day

PROJECT_KEY="$1"

echo "🌙 Day Wrap-up"
echo "=============="
echo ""

# What you accomplished
echo "✅ Completed Today:"
TODAY_DONE=$(acli jira workitem search \
  --jql "project = $PROJECT_KEY AND assignee = currentUser() AND status changed to Done after startOfDay()" \
  --output json)

TODAY_COUNT=$(echo "$TODAY_DONE" | jq '.total')
if [ "$TODAY_COUNT" -gt 0 ]; then
  echo "$TODAY_DONE" | jq -r '.issues[] | "  - \(.key): \(.fields.summary)"'
  echo ""
  echo "Great work! $TODAY_COUNT issues completed! 🎉"
else
  echo "  - No issues completed today"
  echo ""
  # Check progress
  UPDATED=$(acli jira workitem search \
    --jql "project = $PROJECT_KEY AND assignee = currentUser() AND updated >= startOfDay() AND status != Done" \
    --output json | jq '.total')

  if [ "$UPDATED" -gt 0 ]; then
    echo "But you made progress on $UPDATED issues 👍"
  fi
fi
echo ""

# Still in progress
echo "🔄 Still In Progress:"
IN_PROGRESS=$(acli jira workitem search \
  --jql "project = $PROJECT_KEY AND assignee = currentUser() AND status = 'In Progress'" \
  --output json)

IN_PROGRESS_COUNT=$(echo "$IN_PROGRESS" | jq '.total')
if [ "$IN_PROGRESS_COUNT" -gt 0 ]; then
  echo "$IN_PROGRESS" | jq -r '.issues[] | "  - \(.key): \(.fields.summary)"'
  echo ""
  echo "Continue these tomorrow"
fi

echo ""
echo "Rest well! See you tomorrow 👋"
```

### Auto-cleanup Old Issues

```bash
#!/bin/bash
# cleanup-old-issues.sh - Clean up old completed issues

PROJECT_KEY="$1"
DAYS="${2:-90}"

echo "Cleaning up issues completed more than $DAYS days ago"
echo "====================================================="

# Find old completed issues
OLD_ISSUES=$(acli jira workitem search \
  --jql "project = $PROJECT_KEY AND status = Done AND resolved < -${DAYS}d" \
  --output json)

COUNT=$(echo "$OLD_ISSUES" | jq '.total')

if [ "$COUNT" -eq 0 ]; then
  echo "No old issues to clean up"
  exit 0
fi

echo "Found $COUNT issues to archive"
echo ""

# Show issues
echo "$OLD_ISSUES" | jq -r '.issues[] | "\(.key): \(.fields.summary) (completed: \(.fields.resolutiondate[:10]))"'
echo ""

read -p "Archive these issues? (yes/no): " CONFIRM

if [ "$CONFIRM" == "yes" ]; then
  KEYS=$(echo "$OLD_ISSUES" | jq -r '.issues[].key' | tr '\n' ',' | sed 's/,$//')
  acli jira workitem archive --key "$KEYS"
  echo "✓ Issues archived"
else
  echo "Cancelled"
fi
```

## Time Management

### Pomodoro Timer Integration

```bash
#!/bin/bash
# pomodoro-jira.sh - Pomodoro timer with Jira integration

ISSUE_KEY="$1"
DURATION="${2:-25}"  # minutes

if [ -z "$ISSUE_KEY" ]; then
  echo "Usage: $0 <issue-key> [duration-in-minutes]"
  exit 1
fi

# Move to in progress
echo "Starting Pomodoro for $ISSUE_KEY ($DURATION minutes)"
acli jira workitem transition --key "$ISSUE_KEY" --status "In Progress"

# Add start comment
acli jira workitem comment --key "$ISSUE_KEY" --body "Started working: $(date '+%Y-%m-%d %H:%M')"

# Timer
echo "🍅 Focus time: $DURATION minutes"
echo "Work started at: $(date '+%H:%M')"

sleep $((DURATION * 60))

# Alert
echo ""
echo "🔔 Pomodoro complete!"
echo ""

# Log time (if supported)
read -p "Log this time to Jira? (yes/no): " LOG
if [ "$LOG" == "yes" ]; then
  acli jira workitem comment \
    --key "$ISSUE_KEY" \
    --body "Pomodoro completed: ${DURATION}m of focused work"
fi

# Check if done
read -p "Is this issue complete? (yes/no): " COMPLETE
if [ "$COMPLETE" == "yes" ]; then
  acli jira workitem transition --key "$ISSUE_KEY" --status "Done"
  echo "✓ Issue marked complete"
fi
```

### Time Tracking

```bash
#!/bin/bash
# time-tracker.sh - Simple time tracking

PROJECT_KEY="$1"
REPORT_FILE="time-report-$(date +%Y-%m).csv"

# Initialize report
if [ ! -f "$REPORT_FILE" ]; then
  echo "Date,Issue,Summary,Hours" > "$REPORT_FILE"
fi

# Log time
log_time() {
  ISSUE="$1"
  HOURS="$2"

  SUMMARY=$(acli jira workitem view --key "$ISSUE" --output json | jq -r '.fields.summary')
  echo "$(date +%Y-%m-%d),$ISSUE,\"$SUMMARY\",$HOURS" >> "$REPORT_FILE"

  echo "✓ Logged $HOURS hours on $ISSUE"
}

# View weekly summary
weekly_summary() {
  WEEK_START=$(date -d '7 days ago' +%Y-%m-%d)

  echo "Time Summary (last 7 days)"
  echo "=========================="

  grep -E "^$WEEK_START" "$REPORT_FILE" | \
    awk -F',' '{sum += $4} END {print "Total hours: " sum}'

  echo ""
  echo "By issue:"
  grep -E "^$WEEK_START" "$REPORT_FILE" | \
    awk -F',' '{issues[$2] += $4} END {for (i in issues) print i ": " issues[i] "h"}'
}

# Commands
case "$2" in
  log) log_time "$3" "$4" ;;
  summary) weekly_summary ;;
  *)
    echo "Usage: $0 <project-key> {log|summary}"
    echo "  log <issue> <hours>  - Log time spent"
    echo "  summary              - Show weekly summary"
    ;;
esac
```

## Common Solo Workflows

### Workflow 1: Feature Development Cycle

```bash
#!/bin/bash
# feature-workflow.sh - Complete feature development workflow

PROJECT_KEY="$1"
FEATURE_NAME="$2"

MY_EMAIL=$(acli jira auth status | grep Email | awk '{print $2}')

# 1. Create feature issue
echo "Step 1: Creating feature issue..."
FEATURE_KEY=$(acli jira workitem create \
  --project "$PROJECT_KEY" \
  --type "Story" \
  --summary "$FEATURE_NAME" \
  --assignee "$MY_EMAIL" \
  --label "feature" \
  --output json | jq -r '.key')

echo "✓ Created: $FEATURE_KEY"

# 2. Break down into tasks
echo ""
echo "Step 2: Breaking down into tasks..."
read -p "How many subtasks? " NUM_TASKS

for i in $(seq 1 $NUM_TASKS); do
  read -p "Subtask $i: " TASK_SUMMARY
  acli jira workitem create \
    --project "$PROJECT_KEY" \
    --type "Subtask" \
    --summary "$TASK_SUMMARY" \
    --parent "$FEATURE_KEY" \
    --assignee "$MY_EMAIL"
done

# 3. Start work
echo ""
echo "Step 3: Starting work..."
acli jira workitem transition --key "$FEATURE_KEY" --status "In Progress"

# 4. Show task list
echo ""
echo "Feature tasks:"
acli jira workitem search \
  --jql "parent = $FEATURE_KEY" \
  --output table

echo ""
echo "Start working on tasks. Mark complete when done:"
echo "  acli jira workitem transition --key <subtask-key> --status Done"
```

### Workflow 2: Bug Fix Workflow

```bash
#!/bin/bash
# bugfix-workflow.sh - Quick bug fix workflow

PROJECT_KEY="$1"
BUG_DESCRIPTION="$2"

MY_EMAIL=$(acli jira auth status | grep Email | awk '{print $2}')

echo "Bug Fix Workflow"
echo "================"

# 1. Create bug
echo "Creating bug issue..."
BUG_KEY=$(acli jira workitem create \
  --project "$PROJECT_KEY" \
  --type "Bug" \
  --summary "$BUG_DESCRIPTION" \
  --priority "High" \
  --assignee "$MY_EMAIL" \
  --output json | jq -r '.key')

echo "✓ Bug created: $BUG_KEY"

# 2. Add details
read -p "Steps to reproduce: " STEPS
read -p "Expected behavior: " EXPECTED
read -p "Actual behavior: " ACTUAL

DESCRIPTION="## Steps to Reproduce
$STEPS

## Expected
$EXPECTED

## Actual
$ACTUAL"

acli jira workitem edit --key "$BUG_KEY" --description "$DESCRIPTION"

# 3. Start fix
acli jira workitem transition --key "$BUG_KEY" --status "In Progress"

echo ""
echo "Bug $BUG_KEY ready to fix!"
echo "When done:"
echo "  acli jira workitem transition --key $BUG_KEY --status Done"
echo "  acli jira workitem comment --key $BUG_KEY --body 'Fix: <description>'"
```

### Workflow 3: Idea Capture

```bash
#!/bin/bash
# capture-idea.sh - Quick idea capture

PROJECT_KEY="$1"
IDEA="$2"

MY_EMAIL=$(acli jira auth status | grep Email | awk '{print $2}')

echo "Capturing idea..."

IDEA_KEY=$(acli jira workitem create \
  --project "$PROJECT_KEY" \
  --type "Task" \
  --summary "$IDEA" \
  --priority "Low" \
  --assignee "$MY_EMAIL" \
  --label "idea" \
  --label "backlog" \
  --output json | jq -r '.key')

echo "✓ Idea captured: $IDEA_KEY"

# Optional details
read -p "Add details? (yes/no): " ADD_DETAILS
if [ "$ADD_DETAILS" == "yes" ]; then
  read -p "Why is this valuable? " WHY
  read -p "What's the effort? (Low/Medium/High): " EFFORT

  DESCRIPTION="## Value
$WHY

## Estimated Effort
$EFFORT

## Status
Idea - not yet prioritized"

  acli jira workitem edit --key "$IDEA_KEY" --description "$DESCRIPTION"
  echo "✓ Details added"
fi

echo ""
echo "Idea saved. Review later with:"
echo "  acli jira workitem search --jql \"project = $PROJECT_KEY AND labels = idea\""
```

## Tips and Best Practices

1. **Keep it simple**: Don't over-engineer personal workflows
2. **Regular cleanup**: Archive or close old completed issues monthly
3. **Limit WIP**: Focus on 2-3 issues at a time
4. **Daily reviews**: Quick daily standup with yourself
5. **Weekly planning**: Plan next week's priorities
6. **Use labels**: Organize with consistent labels
7. **Quick capture**: Have fast way to capture ideas
8. **Celebrate wins**: Acknowledge completed work
9. **Track time**: Monitor where your time goes
10. **Automate routine**: Script repetitive tasks

## Quick Reference

```bash
# My work
acli jira workitem search --jql "assignee = currentUser() AND status != Done"

# Create task
acli jira workitem create --project PROJ --type Task --summary "Do thing" --assignee me@email.com

# Start work
acli jira workitem transition --key PROJ-123 --status "In Progress"

# Complete
acli jira workitem transition --key PROJ-123 --status Done

# Today's completed
acli jira workitem search --jql "assignee = currentUser() AND status changed to Done after startOfDay()"

# This week's completed
acli jira workitem search --jql "assignee = currentUser() AND status = Done AND resolved >= -7d"
```

## Next Steps

- **Work Items**: See [WORKITEM.md](WORKITEM.md)
- **Projects**: See [PROJECT.md](PROJECT.md)
- **Sprints**: See [SPRINT.md](SPRINT.md)
- **Team Workflows**: See [TEAM.md](TEAM.md)
