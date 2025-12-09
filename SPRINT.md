# Sprint and Board Management Guide

Comprehensive guide to managing Jira sprints and agile boards using Atlassian CLI (acli).

## Table of Contents
- [Overview](#overview)
- [Board Operations](#board-operations)
- [Sprint Management](#sprint-management)
- [Sprint Planning](#sprint-planning)
- [Sprint Reports](#sprint-reports)
- [Kanban Workflows](#kanban-workflows)
- [Scrum Workflows](#scrum-workflows)
- [Team Velocity](#team-velocity)

## Overview

Jira supports two main agile methodologies:
- **Scrum**: Work in time-boxed sprints with planning, execution, and review
- **Kanban**: Continuous flow with WIP (Work In Progress) limits

Boards visualize work items and their status. Sprints organize work into iterations.

Commands:
- `acli jira board` - Board operations
- `acli jira sprint` - Sprint operations

## Board Operations

### Search for Boards

**Find all boards:**
```bash
acli jira board search --query ""
```

**Search by name:**
```bash
acli jira board search --query "Team Board"
```

**JSON output for parsing:**
```bash
acli jira board search --query "" --output json
```

**Extract board IDs:**
```bash
# Get all board IDs and names
acli jira board search --query "" --output json | jq -r '.values[] | "\(.id): \(.name)"'
```

### Find Specific Board Types

**Filter Scrum boards:**
```bash
acli jira board search --query "" --output json | jq '.values[] | select(.type == "scrum")'
```

**Filter Kanban boards:**
```bash
acli jira board search --query "" --output json | jq '.values[] | select(.type == "kanban")'
```

### Find Board by Project

```bash
#!/bin/bash
# find-board-for-project.sh <project-key>

PROJECT_KEY="$1"

echo "Searching for boards in project $PROJECT_KEY..."

acli jira board search --query "$PROJECT_KEY" --output json | \
  jq -r '.values[] | "\(.id): \(.name) (\(.type))"'
```

### List Board Sprints

**Get all sprints for a board:**
```bash
acli jira board list-sprints --board-id "123"
```

**JSON output:**
```bash
acli jira board list-sprints --board-id "123" --output json
```

**Filter active sprints:**
```bash
acli jira board list-sprints --board-id "123" --output json | \
  jq '.values[] | select(.state == "active")'
```

**Filter future sprints:**
```bash
acli jira board list-sprints --board-id "123" --output json | \
  jq '.values[] | select(.state == "future")'
```

**Filter closed sprints:**
```bash
acli jira board list-sprints --board-id "123" --output json | \
  jq '.values[] | select(.state == "closed")'
```

### Get Board Details

```bash
#!/bin/bash
# board-details.sh <board-id>

BOARD_ID="$1"

echo "Board Details"
echo "============="

# Board info
BOARD_INFO=$(acli jira board search --query "" --output json | jq ".values[] | select(.id == $BOARD_ID)")

echo "Name: $(echo $BOARD_INFO | jq -r '.name')"
echo "Type: $(echo $BOARD_INFO | jq -r '.type')"

# Sprint count
SPRINT_COUNT=$(acli jira board list-sprints --board-id "$BOARD_ID" --output json | jq '.values | length')
echo "Total Sprints: $SPRINT_COUNT"

# Active sprint
ACTIVE_SPRINT=$(acli jira board list-sprints --board-id "$BOARD_ID" --output json | \
  jq -r '.values[] | select(.state == "active") | .name')

if [ -n "$ACTIVE_SPRINT" ]; then
  echo "Active Sprint: $ACTIVE_SPRINT"
else
  echo "Active Sprint: None"
fi
```

## Sprint Management

### List Sprint Work Items

**View all issues in a sprint:**
```bash
acli jira sprint list-workitems --sprint-id "456"
```

**JSON output:**
```bash
acli jira sprint list-workitems --sprint-id "456" --output json
```

**Table format:**
```bash
acli jira sprint list-workitems --sprint-id "456" --output table
```

### Filter Sprint Issues

**In Progress issues:**
```bash
acli jira sprint list-workitems --sprint-id "456" --output json | \
  jq '.issues[] | select(.fields.status.name == "In Progress")'
```

**Unassigned issues:**
```bash
acli jira sprint list-workitems --sprint-id "456" --output json | \
  jq '.issues[] | select(.fields.assignee == null)'
```

**By assignee:**
```bash
#!/bin/bash
# sprint-by-assignee.sh <sprint-id>

SPRINT_ID="$1"

echo "Sprint Issues by Assignee"
echo "========================="

acli jira sprint list-workitems --sprint-id "$SPRINT_ID" --output json | \
  jq -r '.issues[] | .fields.assignee.displayName // "Unassigned"' | \
  sort | uniq -c | sort -rn
```

**High priority issues:**
```bash
acli jira sprint list-workitems --sprint-id "456" --output json | \
  jq '.issues[] | select(.fields.priority.name == "High" or .fields.priority.name == "Critical")'
```

### Sprint Issue Counts

```bash
#!/bin/bash
# sprint-counts.sh <sprint-id>

SPRINT_ID="$1"

DATA=$(acli jira sprint list-workitems --sprint-id "$SPRINT_ID" --output json)

echo "Sprint $SPRINT_ID Summary"
echo "======================="

# Total
TOTAL=$(echo $DATA | jq '.issues | length')
echo "Total Issues: $TOTAL"

# By status
echo ""
echo "By Status:"
echo $DATA | jq -r '.issues[].fields.status.name' | sort | uniq -c | sort -rn

# By type
echo ""
echo "By Type:"
echo $DATA | jq -r '.issues[].fields.issuetype.name' | sort | uniq -c | sort -rn

# By priority
echo ""
echo "By Priority:"
echo $DATA | jq -r '.issues[].fields.priority.name' | sort | uniq -c | sort -rn
```

## Sprint Planning

### Create Sprint Backlog

```bash
#!/bin/bash
# create-sprint-backlog.sh <sprint-id> <project-key>

SPRINT_ID="$1"
PROJECT_KEY="$2"

echo "Creating Sprint Backlog"
echo "======================"

# Find unassigned high priority issues
ISSUES=$(acli jira workitem search \
  --jql "project = $PROJECT_KEY AND status = 'To Do' AND priority in (High, Critical) AND assignee is EMPTY ORDER BY priority DESC" \
  --output json | jq -r '.issues[].key')

COUNT=0
for ISSUE in $ISSUES; do
  SUMMARY=$(acli jira workitem view --key "$ISSUE" --output json | jq -r '.fields.summary')
  echo "Adding $ISSUE: $SUMMARY"

  # Add sprint label or field (adjust based on your setup)
  acli jira workitem edit --key "$ISSUE" --label "sprint-$SPRINT_ID"

  COUNT=$((COUNT + 1))

  # Limit to reasonable sprint size
  if [ $COUNT -ge 20 ]; then
    break
  fi
done

echo ""
echo "Added $COUNT issues to sprint backlog"
```

### Assign Sprint Work

```bash
#!/bin/bash
# assign-sprint-work.sh <sprint-id>

SPRINT_ID="$1"

echo "Assigning Sprint Work"
echo "===================="

# Get unassigned issues in sprint
ISSUES=$(acli jira workitem search \
  --jql "sprint = $SPRINT_ID AND assignee is EMPTY" \
  --output json | jq -r '.issues[].key')

# Team members (adjust for your team)
TEAM=("alice@example.com" "bob@example.com" "charlie@example.com")
TEAM_SIZE=${#TEAM[@]}
INDEX=0

for ISSUE in $ISSUES; do
  ASSIGNEE="${TEAM[$INDEX]}"
  echo "Assigning $ISSUE to $ASSIGNEE"

  acli jira workitem assign --key "$ISSUE" --assignee "$ASSIGNEE"

  INDEX=$(( (INDEX + 1) % TEAM_SIZE ))
done

echo "Sprint work assigned"
```

### Balance Sprint Load

```bash
#!/bin/bash
# balance-sprint-load.sh <sprint-id>

SPRINT_ID="$1"

echo "Sprint Load Balance"
echo "==================="

# Count issues per assignee
acli jira sprint list-workitems --sprint-id "$SPRINT_ID" --output json | \
  jq -r '.issues[] | .fields.assignee.emailAddress // "unassigned"' | \
  sort | uniq -c | sort -rn | \
  while read COUNT EMAIL; do
    NAME=$(acli jira sprint list-workitems --sprint-id "$SPRINT_ID" --output json | \
      jq -r ".issues[] | select(.fields.assignee.emailAddress == \"$EMAIL\") | .fields.assignee.displayName" | head -1)
    echo "$COUNT issues - ${NAME:-Unassigned}"
  done
```

## Sprint Reports

### Sprint Burndown

```bash
#!/bin/bash
# sprint-burndown.sh <sprint-id>

SPRINT_ID="$1"

echo "Sprint Burndown Report"
echo "====================="

DATA=$(acli jira sprint list-workitems --sprint-id "$SPRINT_ID" --output json)

# Total story points (if using points)
TOTAL_POINTS=$(echo $DATA | jq '[.issues[].fields.customfield_10016 // 0] | add')
echo "Total Story Points: $TOTAL_POINTS"

# Remaining story points
REMAINING_POINTS=$(echo $DATA | jq '[.issues[] | select(.fields.status.name != "Done") | .fields.customfield_10016 // 0] | add')
echo "Remaining Points: $REMAINING_POINTS"

# Completed story points
COMPLETED_POINTS=$(echo $DATA | jq '[.issues[] | select(.fields.status.name == "Done") | .fields.customfield_10016 // 0] | add')
echo "Completed Points: $COMPLETED_POINTS"

# Percentage complete
if [ "$TOTAL_POINTS" != "0" ]; then
  PERCENT=$(echo "scale=2; ($COMPLETED_POINTS / $TOTAL_POINTS) * 100" | bc)
  echo "Progress: ${PERCENT}%"
fi
```

### Sprint Velocity Report

```bash
#!/bin/bash
# sprint-velocity.sh <board-id> <num-sprints>

BOARD_ID="$1"
NUM_SPRINTS="${2:-5}"

echo "Sprint Velocity Report (Last $NUM_SPRINTS Sprints)"
echo "=================================================="

# Get closed sprints
SPRINTS=$(acli jira board list-sprints --board-id "$BOARD_ID" --output json | \
  jq -r '.values[] | select(.state == "closed") | .id' | head -n $NUM_SPRINTS)

TOTAL_VELOCITY=0
COUNT=0

for SPRINT_ID in $SPRINTS; do
  SPRINT_NAME=$(acli jira board list-sprints --board-id "$BOARD_ID" --output json | \
    jq -r ".values[] | select(.id == $SPRINT_ID) | .name")

  COMPLETED=$(acli jira sprint list-workitems --sprint-id "$SPRINT_ID" --output json | \
    jq '[.issues[] | select(.fields.status.name == "Done") | .fields.customfield_10016 // 0] | add // 0')

  echo "$SPRINT_NAME: $COMPLETED points"

  TOTAL_VELOCITY=$(echo "$TOTAL_VELOCITY + $COMPLETED" | bc)
  COUNT=$((COUNT + 1))
done

if [ $COUNT -gt 0 ]; then
  AVG_VELOCITY=$(echo "scale=2; $TOTAL_VELOCITY / $COUNT" | bc)
  echo ""
  echo "Average Velocity: $AVG_VELOCITY points per sprint"
fi
```

### Sprint Status Report

```bash
#!/bin/bash
# sprint-status.sh <sprint-id>

SPRINT_ID="$1"

echo "Sprint Status Report"
echo "===================="
echo "Sprint ID: $SPRINT_ID"
echo ""

DATA=$(acli jira sprint list-workitems --sprint-id "$SPRINT_ID" --output json)

# Total issues
TOTAL=$(echo $DATA | jq '.issues | length')

# By status
TO_DO=$(echo $DATA | jq '[.issues[] | select(.fields.status.name == "To Do")] | length')
IN_PROGRESS=$(echo $DATA | jq '[.issues[] | select(.fields.status.name == "In Progress")] | length')
DONE=$(echo $DATA | jq '[.issues[] | select(.fields.status.name == "Done")] | length')

echo "Total Issues: $TOTAL"
echo "  To Do: $TO_DO"
echo "  In Progress: $IN_PROGRESS"
echo "  Done: $DONE"
echo ""

# Progress percentage
if [ $TOTAL -gt 0 ]; then
  PERCENT=$(echo "scale=2; ($DONE / $TOTAL) * 100" | bc)
  echo "Progress: ${PERCENT}%"
fi

# Blocked issues
BLOCKED=$(echo $DATA | jq '[.issues[] | select(.fields.status.name == "Blocked")] | length')
if [ $BLOCKED -gt 0 ]; then
  echo ""
  echo "⚠️  Blocked Issues: $BLOCKED"
  echo $DATA | jq -r '.issues[] | select(.fields.status.name == "Blocked") | "  - \(.key): \(.fields.summary)"'
fi

# Unassigned
UNASSIGNED=$(echo $DATA | jq '[.issues[] | select(.fields.assignee == null)] | length')
if [ $UNASSIGNED -gt 0 ]; then
  echo ""
  echo "⚠️  Unassigned Issues: $UNASSIGNED"
fi
```

## Kanban Workflows

### View Kanban Board State

```bash
#!/bin/bash
# kanban-state.sh <board-id>

BOARD_ID="$1"
PROJECT_KEY="$2"

echo "Kanban Board State"
echo "=================="

# Get all issues on the board (use project filter)
DATA=$(acli jira workitem search --jql "project = $PROJECT_KEY AND status != Done" --output json)

# Count by status
echo "Current Work:"
echo $DATA | jq -r '.issues[].fields.status.name' | sort | uniq -c | sort -rn

# WIP (In Progress)
WIP=$(echo $DATA | jq '[.issues[] | select(.fields.status.name == "In Progress")] | length')
echo ""
echo "Work in Progress: $WIP"

# Identify bottlenecks
MAX_STATUS=$(echo $DATA | jq -r '.issues[].fields.status.name' | sort | uniq -c | sort -rn | head -1)
echo "Potential Bottleneck: $MAX_STATUS"
```

### Add to Kanban Backlog

```bash
#!/bin/bash
# add-to-kanban.sh <project-key>

PROJECT_KEY="$1"

read -p "Summary: " SUMMARY
read -p "Type (Task/Bug/Story): " TYPE
read -p "Priority (Low/Medium/High): " PRIORITY

acli jira workitem create \
  --project "$PROJECT_KEY" \
  --type "$TYPE" \
  --summary "$SUMMARY" \
  --priority "$PRIORITY" \
  --label "kanban"

echo "Added to Kanban backlog"
```

### Limit WIP

```bash
#!/bin/bash
# check-wip-limit.sh <project-key> <wip-limit>

PROJECT_KEY="$1"
WIP_LIMIT="${2:-5}"

# Count In Progress issues
WIP=$(acli jira workitem search \
  --jql "project = $PROJECT_KEY AND status = 'In Progress'" \
  --output json | jq '.total')

echo "Current WIP: $WIP / $WIP_LIMIT"

if [ $WIP -ge $WIP_LIMIT ]; then
  echo "⚠️  WIP LIMIT REACHED!"
  echo "Complete existing work before starting new items"
  exit 1
else
  AVAILABLE=$((WIP_LIMIT - WIP))
  echo "✓ Can start $AVAILABLE more items"
fi
```

## Scrum Workflows

### Sprint Start Workflow

```bash
#!/bin/bash
# sprint-start.sh <sprint-id> <board-id>

SPRINT_ID="$1"
BOARD_ID="$2"

echo "Sprint Start Workflow"
echo "===================="

# 1. Review sprint backlog
echo "Step 1: Sprint Backlog"
acli jira sprint list-workitems --sprint-id "$SPRINT_ID" --output table

# 2. Ensure all issues are assigned
UNASSIGNED=$(acli jira sprint list-workitems --sprint-id "$SPRINT_ID" --output json | \
  jq '[.issues[] | select(.fields.assignee == null)] | length')

if [ $UNASSIGNED -gt 0 ]; then
  echo ""
  echo "⚠️  Warning: $UNASSIGNED unassigned issues"
  read -p "Assign issues now? (yes/no): " ASSIGN
  if [ "$ASSIGN" == "yes" ]; then
    bash assign-sprint-work.sh "$SPRINT_ID"
  fi
fi

# 3. Set sprint goals (comment on issues)
read -p "Sprint goal: " GOAL
echo "Sprint Goal: $GOAL" > sprint-goal.txt

echo ""
echo "Sprint started!"
echo "Goal: $GOAL"
```

### Daily Standup Report

```bash
#!/bin/bash
# daily-standup.sh <sprint-id> <assignee>

SPRINT_ID="$1"
ASSIGNEE="${2:-$(acli jira auth status | grep Email | awk '{print $2}')}"

echo "Daily Standup Report"
echo "===================="
echo "For: $ASSIGNEE"
echo "Date: $(date '+%Y-%m-%d')"
echo ""

# Yesterday's updates
echo "Yesterday (updated in last 24h):"
acli jira workitem search \
  --jql "sprint = $SPRINT_ID AND assignee = \"$ASSIGNEE\" AND updated >= -1d" \
  --output json | jq -r '.issues[] | "  \(.key): \(.fields.summary) [\(.fields.status.name)]"'

echo ""

# Today (in progress)
echo "Today (in progress):"
acli jira workitem search \
  --jql "sprint = $SPRINT_ID AND assignee = \"$ASSIGNEE\" AND status = 'In Progress'" \
  --output json | jq -r '.issues[] | "  \(.key): \(.fields.summary)"'

echo ""

# Blockers
echo "Blockers:"
BLOCKED=$(acli jira workitem search \
  --jql "sprint = $SPRINT_ID AND assignee = \"$ASSIGNEE\" AND status = 'Blocked'" \
  --output json | jq '.total')

if [ "$BLOCKED" -gt 0 ]; then
  acli jira workitem search \
    --jql "sprint = $SPRINT_ID AND assignee = \"$ASSIGNEE\" AND status = 'Blocked'" \
    --output json | jq -r '.issues[] | "  ⚠️  \(.key): \(.fields.summary)"'
else
  echo "  None"
fi
```

### Sprint Retrospective Data

```bash
#!/bin/bash
# sprint-retro.sh <sprint-id>

SPRINT_ID="$1"

echo "Sprint Retrospective Data"
echo "========================="

DATA=$(acli jira sprint list-workitems --sprint-id "$SPRINT_ID" --output json)

# Completion rate
TOTAL=$(echo $DATA | jq '.issues | length')
DONE=$(echo $DATA | jq '[.issues[] | select(.fields.status.name == "Done")] | length')
COMPLETION=$(echo "scale=2; ($DONE / $TOTAL) * 100" | bc)

echo "Completion Rate: $DONE/$TOTAL ($COMPLETION%)"
echo ""

# What went well
echo "Completed On Time:"
echo $DATA | jq -r '.issues[] | select(.fields.status.name == "Done") | "  ✓ \(.key): \(.fields.summary)"'
echo ""

# What didn't go well
echo "Incomplete:"
echo $DATA | jq -r '.issues[] | select(.fields.status.name != "Done") | "  ✗ \(.key): \(.fields.summary) [\(.fields.status.name)]"'
echo ""

# Team velocity
VELOCITY=$(echo $DATA | jq '[.issues[] | select(.fields.status.name == "Done") | .fields.customfield_10016 // 1] | add')
echo "Velocity: $VELOCITY points"
```

## Team Velocity

### Calculate Team Velocity

```bash
#!/bin/bash
# team-velocity.sh <board-id> <num-sprints>

BOARD_ID="$1"
NUM_SPRINTS="${2:-5}"

echo "Team Velocity Analysis"
echo "====================="

SPRINTS=$(acli jira board list-sprints --board-id "$BOARD_ID" --output json | \
  jq -r '.values[] | select(.state == "closed") | "\(.id)|\(.name)"' | head -n $NUM_SPRINTS)

echo "Sprint,Committed,Completed,Velocity" > velocity.csv

TOTAL_COMMITTED=0
TOTAL_COMPLETED=0
COUNT=0

echo "$SPRINTS" | while IFS='|' read SPRINT_ID SPRINT_NAME; do
  DATA=$(acli jira sprint list-workitems --sprint-id "$SPRINT_ID" --output json)

  COMMITTED=$(echo $DATA | jq '.issues | length')
  COMPLETED=$(echo $DATA | jq '[.issues[] | select(.fields.status.name == "Done")] | length')

  VELOCITY=$(echo "scale=2; ($COMPLETED / $COMMITTED) * 100" | bc)

  echo "$SPRINT_NAME,$COMMITTED,$COMPLETED,$VELOCITY%" | tee -a velocity.csv

  TOTAL_COMMITTED=$((TOTAL_COMMITTED + COMMITTED))
  TOTAL_COMPLETED=$((TOTAL_COMPLETED + COMPLETED))
  COUNT=$((COUNT + 1))
done

if [ $COUNT -gt 0 ]; then
  AVG_VELOCITY=$(echo "scale=2; ($TOTAL_COMPLETED / $TOTAL_COMMITTED) * 100" | bc)
  echo ""
  echo "Average Team Velocity: ${AVG_VELOCITY}%"
fi

echo "Data saved to velocity.csv"
```

### Predict Sprint Capacity

```bash
#!/bin/bash
# predict-capacity.sh <board-id>

BOARD_ID="$1"

echo "Sprint Capacity Prediction"
echo "=========================="

# Calculate average velocity from last 3 sprints
RECENT_SPRINTS=$(acli jira board list-sprints --board-id "$BOARD_ID" --output json | \
  jq -r '.values[] | select(.state == "closed") | .id' | head -n 3)

TOTAL_COMPLETED=0
COUNT=0

for SPRINT_ID in $RECENT_SPRINTS; do
  COMPLETED=$(acli jira sprint list-workitems --sprint-id "$SPRINT_ID" --output json | \
    jq '[.issues[] | select(.fields.status.name == "Done")] | length')

  TOTAL_COMPLETED=$((TOTAL_COMPLETED + COMPLETED))
  COUNT=$((COUNT + 1))
done

if [ $COUNT -gt 0 ]; then
  AVG_CAPACITY=$(echo "scale=0; $TOTAL_COMPLETED / $COUNT" | bc)
  echo "Average Capacity: $AVG_CAPACITY issues per sprint"
  echo ""
  echo "Recommendation: Plan for approximately $AVG_CAPACITY issues in next sprint"
else
  echo "Not enough historical data"
fi
```

## Quick Reference

### Common Commands

```bash
# Search boards
acli jira board search --query "Team Board"

# List board sprints
acli jira board list-sprints --board-id 123

# View sprint work items
acli jira sprint list-workitems --sprint-id 456
```

### Sprint Workflow

```
Plan → Start → Execute → Review → Retrospective
  ↓      ↓        ↓         ↓          ↓
Issues Assign  Update   Complete   Learn
```

## Next Steps

- **Work Items**: See [WORKITEM.md](WORKITEM.md)
- **Projects**: See [PROJECT.md](PROJECT.md)
- **Team Workflows**: See [TEAM.md](TEAM.md)
- **Solo Development**: See [SOLO-DEV.md](SOLO-DEV.md)
