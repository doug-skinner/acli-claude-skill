# Team Collaboration Workflows

Comprehensive guide for team collaboration patterns and workflows using Atlassian CLI (acli) for Jira.

## Table of Contents
- [Team Sprint Planning](#team-sprint-planning)
- [Issue Assignment and Triage](#issue-assignment-and-triage)
- [Sprint Execution](#sprint-execution)
- [Team Communication](#team-communication)
- [Release Coordination](#release-coordination)
- [Team Reporting](#team-reporting)
- [Onboarding New Team Members](#onboarding-new-team-members)
- [Common Team Workflows](#common-team-workflows)

## Team Sprint Planning

### Sprint Planning Meeting Workflow

```bash
#!/bin/bash
# sprint-planning.sh - Facilitate sprint planning meeting

SPRINT_ID="$1"
PROJECT_KEY="$2"
BOARD_ID="$3"

echo "=== Sprint Planning Meeting ==="
echo "Sprint ID: $SPRINT_ID"
echo "Project: $PROJECT_KEY"
echo ""

# 1. Review previous sprint velocity
echo "📊 Previous Sprint Velocity:"
PREV_SPRINTS=$(acli jira board list-sprints --board-id "$BOARD_ID" --output json | \
  jq -r '.values[] | select(.state == "closed") | .id' | head -n 3)

TOTAL=0
COUNT=0
for PREV_SPRINT in $PREV_SPRINTS; do
  COMPLETED=$(acli jira sprint list-workitems --sprint-id "$PREV_SPRINT" --output json | \
    jq '[.issues[] | select(.fields.status.name == "Done")] | length')
  echo "  Sprint $PREV_SPRINT: $COMPLETED issues"
  TOTAL=$((TOTAL + COMPLETED))
  COUNT=$((COUNT + 1))
done

AVG=$(echo "scale=0; $TOTAL / $COUNT" | bc)
echo "  Average: $AVG issues per sprint"
echo ""

# 2. Review backlog priorities
echo "📋 High Priority Backlog Items:"
acli jira workitem search \
  --jql "project = $PROJECT_KEY AND status = 'To Do' AND priority in (High, Critical) ORDER BY priority DESC" \
  --output table
echo ""

# 3. Capacity planning
echo "👥 Team Capacity:"
TEAM=("alice@example.com" "bob@example.com" "charlie@example.com" "diana@example.com")

for MEMBER in "${TEAM[@]}"; do
  CURRENT=$(acli jira workitem search \
    --jql "assignee = \"$MEMBER\" AND status != Done" \
    --output json | jq '.total')
  echo "  $(echo $MEMBER | cut -d'@' -f1): $CURRENT current open issues"
done
echo ""

echo "Recommended sprint capacity: $AVG issues"
echo "Start assigning issues to sprint..."
```

### Bulk Issue Assignment to Sprint

```bash
#!/bin/bash
# assign-to-sprint.sh - Assign selected issues to sprint

SPRINT_ID="$1"
PROJECT_KEY="$2"

echo "Assigning issues to Sprint $SPRINT_ID"
echo "===================================="

# Get candidate issues
CANDIDATES=$(acli jira workitem search \
  --jql "project = $PROJECT_KEY AND status = 'To Do' AND priority in (High, Medium) ORDER BY priority DESC" \
  --output json | jq -r '.issues[].key')

echo "Candidate issues:"
acli jira workitem search \
  --jql "project = $PROJECT_KEY AND status = 'To Do' AND priority in (High, Medium) ORDER BY priority DESC" \
  --output table

echo ""
read -p "Enter issue keys to add to sprint (space-separated): " ISSUES

# Add sprint label to issues
for ISSUE in $ISSUES; do
  echo "Adding $ISSUE to sprint..."
  acli jira workitem edit --key "$ISSUE" --label "sprint-$SPRINT_ID"
done

echo "Issues assigned to sprint"
```

### Sprint Capacity Distribution

```bash
#!/bin/bash
# distribute-sprint-work.sh - Distribute work across team

SPRINT_ID="$1"

echo "Distributing Sprint Work"
echo "======================="

# Get team members
TEAM=("alice@example.com" "bob@example.com" "charlie@example.com" "diana@example.com")
TEAM_SIZE=${#TEAM[@]}

# Get unassigned sprint issues
UNASSIGNED=$(acli jira workitem search \
  --jql "labels = sprint-$SPRINT_ID AND assignee is EMPTY AND status = 'To Do'" \
  --output json | jq -r '.issues[].key')

INDEX=0
for ISSUE in $UNASSIGNED; do
  ASSIGNEE="${TEAM[$INDEX]}"
  echo "Assigning $ISSUE to $ASSIGNEE"

  acli jira workitem assign --key "$ISSUE" --assignee "$ASSIGNEE"

  INDEX=$(( (INDEX + 1) % TEAM_SIZE ))
done

# Show distribution
echo ""
echo "Final Distribution:"
for MEMBER in "${TEAM[@]}"; do
  COUNT=$(acli jira workitem search \
    --jql "labels = sprint-$SPRINT_ID AND assignee = \"$MEMBER\"" \
    --output json | jq '.total')
  echo "  $(echo $MEMBER | cut -d'@' -f1): $COUNT issues"
done
```

## Issue Assignment and Triage

### Daily Triage Workflow

```bash
#!/bin/bash
# daily-triage.sh - Triage new and unassigned issues

PROJECT_KEY="$1"

echo "=== Daily Triage ===$(date +%Y-%m-%d)"
echo ""

# 1. New issues (created in last 24 hours)
echo "📥 New Issues (last 24 hours):"
NEW_COUNT=$(acli jira workitem search \
  --jql "project = $PROJECT_KEY AND created >= -1d" \
  --output json | jq '.total')

if [ "$NEW_COUNT" -gt 0 ]; then
  acli jira workitem search \
    --jql "project = $PROJECT_KEY AND created >= -1d" \
    --output table
  echo ""
fi

# 2. Unassigned issues
echo "⚠️  Unassigned Issues:"
UNASSIGNED=$(acli jira workitem search \
  --jql "project = $PROJECT_KEY AND assignee is EMPTY AND status != Done ORDER BY priority DESC" \
  --output json)

UNASSIGNED_COUNT=$(echo "$UNASSIGNED" | jq '.total')
if [ "$UNASSIGNED_COUNT" -gt 0 ]; then
  echo "$UNASSIGNED" | jq -r '.issues[] | "\(.key): \(.fields.summary) [\(.fields.priority.name)]"'
  echo ""
fi

# 3. High priority unassigned
echo "🔥 High Priority Unassigned:"
HIGH_UNASSIGNED=$(acli jira workitem search \
  --jql "project = $PROJECT_KEY AND assignee is EMPTY AND priority in (High, Critical) AND status != Done" \
  --output json | jq '.total')

if [ "$HIGH_UNASSIGNED" -gt 0 ]; then
  acli jira workitem search \
    --jql "project = $PROJECT_KEY AND assignee is EMPTY AND priority in (High, Critical) AND status != Done" \
    --output table
  echo "⚠️  Action required: Assign these issues ASAP"
fi

echo ""
echo "Triage Summary:"
echo "  New issues: $NEW_COUNT"
echo "  Unassigned: $UNASSIGNED_COUNT"
echo "  High priority unassigned: $HIGH_UNASSIGNED"
```

### Automated Team Assignment

```bash
#!/bin/bash
# auto-assign-team.sh - Round-robin assignment by expertise

PROJECT_KEY="$1"

# Define team and expertise
declare -A BACKEND_TEAM=([alice@example.com]=1 [bob@example.com]=1)
declare -A FRONTEND_TEAM=([charlie@example.com]=1 [diana@example.com]=1)
declare -A DEVOPS_TEAM=([bob@example.com]=1)

# Get unassigned backend issues
BACKEND_ISSUES=$(acli jira workitem search \
  --jql "project = $PROJECT_KEY AND component = Backend AND assignee is EMPTY" \
  --output json | jq -r '.issues[].key')

BACKEND_MEMBERS=($(echo "${!BACKEND_TEAM[@]}"))
INDEX=0

for ISSUE in $BACKEND_ISSUES; do
  ASSIGNEE="${BACKEND_MEMBERS[$INDEX]}"
  echo "Assigning backend issue $ISSUE to $ASSIGNEE"
  acli jira workitem assign --key "$ISSUE" --assignee "$ASSIGNEE"
  INDEX=$(( (INDEX + 1) % ${#BACKEND_MEMBERS[@]} ))
done

# Get unassigned frontend issues
FRONTEND_ISSUES=$(acli jira workitem search \
  --jql "project = $PROJECT_KEY AND component = Frontend AND assignee is EMPTY" \
  --output json | jq -r '.issues[].key')

FRONTEND_MEMBERS=($(echo "${!FRONTEND_TEAM[@]}"))
INDEX=0

for ISSUE in $FRONTEND_ISSUES; do
  ASSIGNEE="${FRONTEND_MEMBERS[$INDEX]}"
  echo "Assigning frontend issue $ISSUE to $ASSIGNEE"
  acli jira workitem assign --key "$ISSUE" --assignee "$ASSIGNEE"
  INDEX=$(( (INDEX + 1) % ${#FRONTEND_MEMBERS[@]} ))
done

echo "Automatic assignment complete"
```

### Workload Balancing

```bash
#!/bin/bash
# balance-workload.sh - Balance team workload

PROJECT_KEY="$1"
TEAM=("alice@example.com" "bob@example.com" "charlie@example.com" "diana@example.com")

echo "Team Workload Analysis"
echo "====================="

# Calculate workload for each team member
declare -A WORKLOADS

for MEMBER in "${TEAM[@]}"; do
  OPEN=$(acli jira workitem search \
    --jql "assignee = \"$MEMBER\" AND status != Done AND project = $PROJECT_KEY" \
    --output json | jq '.total')
  WORKLOADS[$MEMBER]=$OPEN
  echo "$MEMBER: $OPEN issues"
done

# Find min and max
MIN_LOAD=1000
MAX_LOAD=0
MIN_MEMBER=""
MAX_MEMBER=""

for MEMBER in "${!WORKLOADS[@]}"; do
  LOAD=${WORKLOADS[$MEMBER]}
  if [ $LOAD -lt $MIN_LOAD ]; then
    MIN_LOAD=$LOAD
    MIN_MEMBER=$MEMBER
  fi
  if [ $LOAD -gt $MAX_LOAD ]; then
    MAX_LOAD=$LOAD
    MAX_MEMBER=$MEMBER
  fi
done

echo ""
DIFF=$((MAX_LOAD - MIN_LOAD))
if [ $DIFF -gt 3 ]; then
  echo "⚠️  Workload imbalance detected!"
  echo "  Highest: $MAX_MEMBER ($MAX_LOAD issues)"
  echo "  Lowest: $MIN_MEMBER ($MIN_LOAD issues)"
  echo "  Difference: $DIFF issues"
  echo ""

  # Suggest rebalancing
  REBALANCE=$((DIFF / 2))
  echo "Suggestion: Reassign $REBALANCE low-priority issues from $MAX_MEMBER to $MIN_MEMBER"

  # Get reassignment candidates
  acli jira workitem search \
    --jql "assignee = \"$MAX_MEMBER\" AND priority = Low AND status = 'To Do' AND project = $PROJECT_KEY" \
    --output table | head -n $((REBALANCE + 5))
else
  echo "✓ Workload is balanced across team"
fi
```

## Sprint Execution

### Daily Standup Report Generator

```bash
#!/bin/bash
# daily-standup.sh - Generate daily standup report

SPRINT_ID="$1"
DATE=$(date +%Y-%m-%d)

echo "=== Daily Standup Report ==="
echo "Date: $DATE"
echo "Sprint: $SPRINT_ID"
echo ""

# Sprint progress
DATA=$(acli jira sprint list-workitems --sprint-id "$SPRINT_ID" --output json)
TOTAL=$(echo "$DATA" | jq '.issues | length')
DONE=$(echo "$DATA" | jq '[.issues[] | select(.fields.status.name == "Done")] | length')
IN_PROGRESS=$(echo "$DATA" | jq '[.issues[] | select(.fields.status.name == "In Progress")] | length')
TODO=$(echo "$DATA" | jq '[.issues[] | select(.fields.status.name == "To Do")] | length')

echo "📊 Sprint Progress: $DONE/$TOTAL completed"
echo "  ✅ Done: $DONE"
echo "  🔄 In Progress: $IN_PROGRESS"
echo "  📋 To Do: $TODO"
echo ""

# By team member
echo "👥 Team Status:"
TEAM=("alice@example.com" "bob@example.com" "charlie@example.com" "diana@example.com")

for MEMBER in "${TEAM[@]}"; do
  NAME=$(echo $MEMBER | cut -d'@' -f1)
  echo ""
  echo "**$NAME**"

  # Yesterday's updates
  YESTERDAY=$(acli jira workitem search \
    --jql "sprint = $SPRINT_ID AND assignee = \"$MEMBER\" AND updated >= -1d" \
    --output json | jq -r '.issues[] | "  📝 \(.key): \(.fields.summary)"')

  if [ -n "$YESTERDAY" ]; then
    echo "Yesterday:"
    echo "$YESTERDAY"
  fi

  # In progress today
  CURRENT=$(acli jira workitem search \
    --jql "sprint = $SPRINT_ID AND assignee = \"$MEMBER\" AND status = 'In Progress'" \
    --output json | jq -r '.issues[] | "  🔄 \(.key): \(.fields.summary)"')

  if [ -n "$CURRENT" ]; then
    echo "Today:"
    echo "$CURRENT"
  else
    echo "Today: (No items in progress)"
  fi

  # Blockers
  BLOCKED=$(acli jira workitem search \
    --jql "sprint = $SPRINT_ID AND assignee = \"$MEMBER\" AND status = Blocked" \
    --output json | jq '.total')

  if [ "$BLOCKED" -gt 0 ]; then
    echo "Blockers:"
    acli jira workitem search \
      --jql "sprint = $SPRINT_ID AND assignee = \"$MEMBER\" AND status = Blocked" \
      --output json | jq -r '.issues[] | "  ⚠️  \(.key): \(.fields.summary)"'
  fi
done

# Overall blockers
echo ""
ALL_BLOCKED=$(echo "$DATA" | jq '[.issues[] | select(.fields.status.name == "Blocked")] | length')
if [ "$ALL_BLOCKED" -gt 0 ]; then
  echo "🚫 Sprint Blockers ($ALL_BLOCKED):"
  echo "$DATA" | jq -r '.issues[] | select(.fields.status.name == "Blocked") | "  \(.key): \(.fields.summary) (assigned to: \(.fields.assignee.displayName))"'
fi
```

### Sprint Burndown Tracking

```bash
#!/bin/bash
# track-burndown.sh - Track sprint burndown daily

SPRINT_ID="$1"
BURNDOWN_FILE="sprint-${SPRINT_ID}-burndown.csv"

# Initialize CSV if doesn't exist
if [ ! -f "$BURNDOWN_FILE" ]; then
  echo "Date,Remaining,Completed" > "$BURNDOWN_FILE"
fi

# Get current data
DATA=$(acli jira sprint list-workitems --sprint-id "$SPRINT_ID" --output json)
REMAINING=$(echo "$DATA" | jq '[.issues[] | select(.fields.status.name != "Done")] | length')
COMPLETED=$(echo "$DATA" | jq '[.issues[] | select(.fields.status.name == "Done")] | length')

# Append to CSV
echo "$(date +%Y-%m-%d),$REMAINING,$COMPLETED" >> "$BURNDOWN_FILE"

echo "Burndown data recorded:"
echo "  Date: $(date +%Y-%m-%d)"
echo "  Remaining: $REMAINING"
echo "  Completed: $COMPLETED"

# Show trend
echo ""
echo "Sprint Burndown Trend:"
cat "$BURNDOWN_FILE"
```

### Handle Blocked Issues

```bash
#!/bin/bash
# handle-blocked.sh - Identify and escalate blocked issues

SPRINT_ID="$1"

echo "Blocked Issues Management"
echo "========================"

BLOCKED=$(acli jira workitem search \
  --jql "sprint = $SPRINT_ID AND status = Blocked" \
  --output json)

COUNT=$(echo "$BLOCKED" | jq '.total')

if [ "$COUNT" -eq 0 ]; then
  echo "✓ No blocked issues in sprint"
  exit 0
fi

echo "⚠️  Found $COUNT blocked issues:"
echo ""

echo "$BLOCKED" | jq -r '.issues[] | "\(.key): \(.fields.summary)\n  Assignee: \(.fields.assignee.displayName)\n  Blocked since: \(.fields.updated)\n"'

# Check for long-blocked issues
LONG_BLOCKED=$(acli jira workitem search \
  --jql "sprint = $SPRINT_ID AND status = Blocked AND updated < -3d" \
  --output json | jq '.total')

if [ "$LONG_BLOCKED" -gt 0 ]; then
  echo "🚨 CRITICAL: $LONG_BLOCKED issues blocked for more than 3 days!"
  acli jira workitem search \
    --jql "sprint = $SPRINT_ID AND status = Blocked AND updated < -3d" \
    --output table

  echo ""
  echo "Action required: Escalate these issues immediately"
fi
```

## Team Communication

### Sprint Status Updates

```bash
#!/bin/bash
# sprint-status-update.sh - Generate sprint status update

SPRINT_ID="$1"
PROJECT_KEY="$2"

echo "# Sprint Status Update - $(date +%Y-%m-%d)"
echo ""
echo "Sprint ID: $SPRINT_ID"
echo "Project: $PROJECT_KEY"
echo ""

# Overall progress
DATA=$(acli jira sprint list-workitems --sprint-id "$SPRINT_ID" --output json)
TOTAL=$(echo "$DATA" | jq '.issues | length')
DONE=$(echo "$DATA" | jq '[.issues[] | select(.fields.status.name == "Done")] | length')
PERCENT=$(echo "scale=0; ($DONE * 100) / $TOTAL" | bc)

echo "## Progress"
echo "- Total Issues: $TOTAL"
echo "- Completed: $DONE ($PERCENT%)"
echo ""

# Highlights
echo "## Highlights"
RECENT_DONE=$(acli jira workitem search \
  --jql "sprint = $SPRINT_ID AND status = Done AND resolved >= -3d" \
  --output json | jq -r '.issues[] | "- ✅ \(.key): \(.fields.summary)"')

if [ -n "$RECENT_DONE" ]; then
  echo "$RECENT_DONE"
else
  echo "- No recent completions"
fi
echo ""

# Concerns
echo "## Concerns"
BLOCKED=$(echo "$DATA" | jq '[.issues[] | select(.fields.status.name == "Blocked")] | length')
UNASSIGNED=$(echo "$DATA" | jq '[.issues[] | select(.fields.assignee == null)] | length')

if [ "$BLOCKED" -gt 0 ]; then
  echo "- ⚠️  $BLOCKED issues blocked"
fi
if [ "$UNASSIGNED" -gt 0 ]; then
  echo "- ⚠️  $UNASSIGNED issues unassigned"
fi
if [ "$BLOCKED" -eq 0 ] && [ "$UNASSIGNED" -eq 0 ]; then
  echo "- None"
fi
echo ""

# Next steps
echo "## Next Steps"
TODO=$(echo "$DATA" | jq -r '.issues[] | select(.fields.status.name == "To Do") | "- \(.key): \(.fields.summary)"' | head -5)
if [ -n "$TODO" ]; then
  echo "$TODO"
else
  echo "- Sprint nearing completion"
fi
```

### Team Notifications

```bash
#!/bin/bash
# notify-team.sh - Send team notifications via Jira comments

function notify_high_priority() {
  PROJECT_KEY="$1"

  HIGH_PRIORITY=$(acli jira workitem search \
    --jql "project = $PROJECT_KEY AND priority in (High, Critical) AND assignee is EMPTY AND created >= -1d" \
    --output json)

  COUNT=$(echo "$HIGH_PRIORITY" | jq '.total')

  if [ "$COUNT" -gt 0 ]; then
    echo "Found $COUNT new high-priority unassigned issues"

    # Comment on each to notify team
    echo "$HIGH_PRIORITY" | jq -r '.issues[].key' | while read KEY; do
      acli jira workitem comment \
        --key "$KEY" \
        --body "🚨 High priority issue needs assignment @team"
    done
  fi
}

function notify_sprint_end() {
  SPRINT_ID="$1"
  DAYS_REMAINING="$2"

  if [ "$DAYS_REMAINING" -le 2 ]; then
    echo "Sprint ending in $DAYS_REMAINING days - sending reminder"

    # Find incomplete work
    INCOMPLETE=$(acli jira sprint list-workitems --sprint-id "$SPRINT_ID" --output json | \
      jq -r '.issues[] | select(.fields.status.name != "Done") | .key')

    for KEY in $INCOMPLETE; do
      acli jira workitem comment \
        --key "$KEY" \
        --body "⏰ Sprint ending in $DAYS_REMAINING days. Status update needed."
    done
  fi
}

# Run notifications
notify_high_priority "PROJ"
notify_sprint_end "123" "2"
```

## Release Coordination

### Team Release Planning

```bash
#!/bin/bash
# release-planning.sh - Plan team release

VERSION="$1"
PROJECT_KEY="$2"

echo "Release Planning: $VERSION"
echo "=========================="

# 1. Identify release candidates
echo "Release Candidate Issues:"
acli jira workitem search \
  --jql "project = $PROJECT_KEY AND fixVersion = \"$VERSION\" AND status = Done" \
  --output table
echo ""

# 2. Check for incomplete work
INCOMPLETE=$(acli jira workitem search \
  --jql "project = $PROJECT_KEY AND fixVersion = \"$VERSION\" AND status != Done" \
  --output json | jq '.total')

if [ "$INCOMPLETE" -gt 0 ]; then
  echo "⚠️  Warning: $INCOMPLETE issues incomplete for $VERSION"
  acli jira workitem search \
    --jql "project = $PROJECT_KEY AND fixVersion = \"$VERSION\" AND status != Done" \
    --output table
  echo ""
  echo "Options:"
  echo "1. Complete these issues before release"
  echo "2. Move these issues to next release"
  echo ""
fi

# 3. Check for critical bugs
CRITICAL_BUGS=$(acli jira workitem search \
  --jql "project = $PROJECT_KEY AND type = Bug AND priority = Critical AND status != Done" \
  --output json | jq '.total')

if [ "$CRITICAL_BUGS" -gt 0 ]; then
  echo "🚨 CRITICAL: $CRITICAL_BUGS critical bugs open!"
  echo "Cannot release until these are resolved."
  acli jira workitem search \
    --jql "project = $PROJECT_KEY AND type = Bug AND priority = Critical AND status != Done" \
    --output table
fi
```

### Release Checklist Tracking

```bash
#!/bin/bash
# release-checklist.sh - Track release checklist in Jira

VERSION="$1"
PROJECT_KEY="$2"

# Create release tracking issue
RELEASE_ISSUE=$(acli jira workitem create \
  --project "$PROJECT_KEY" \
  --type "Task" \
  --summary "Release $VERSION - Checklist" \
  --description "Release coordination for $VERSION

## Pre-Release
- [ ] All features tested
- [ ] Documentation updated
- [ ] Release notes prepared
- [ ] QA signoff received

## Release
- [ ] Version tagged
- [ ] Deployed to staging
- [ ] Smoke tests passed
- [ ] Deployed to production

## Post-Release
- [ ] Monitoring verified
- [ ] Team notified
- [ ] Customers notified
- [ ] Retrospective scheduled" \
  --label "release" \
  --output json | jq -r '.key')

echo "Release checklist created: $RELEASE_ISSUE"
echo "Track progress at: https://yoursite.atlassian.net/browse/$RELEASE_ISSUE"
```

## Team Reporting

### Weekly Team Report

```bash
#!/bin/bash
# weekly-report.sh - Generate weekly team report

PROJECT_KEY="$1"
WEEK_START=$(date -d '7 days ago' +%Y-%m-%d)

echo "# Weekly Team Report"
echo "Week ending: $(date +%Y-%m-%d)"
echo "Project: $PROJECT_KEY"
echo ""

# Issues completed
echo "## Issues Completed"
COMPLETED=$(acli jira workitem search \
  --jql "project = $PROJECT_KEY AND status = Done AND resolved >= $WEEK_START" \
  --output json)

COMPLETED_COUNT=$(echo "$COMPLETED" | jq '.total')
echo "Total: $COMPLETED_COUNT"
echo ""
echo "$COMPLETED" | jq -r '.issues[] | "- \(.key): \(.fields.summary) (@\(.fields.assignee.displayName))"'
echo ""

# Issues created
echo "## New Issues Created"
CREATED_COUNT=$(acli jira workitem search \
  --jql "project = $PROJECT_KEY AND created >= $WEEK_START" \
  --output json | jq '.total')
echo "Total: $CREATED_COUNT"
echo ""

# Team velocity
echo "## Team Velocity"
echo "Completed: $COMPLETED_COUNT issues"
echo ""

# Blockers
echo "## Current Blockers"
BLOCKED=$(acli jira workitem search \
  --jql "project = $PROJECT_KEY AND status = Blocked" \
  --output json | jq '.total')

if [ "$BLOCKED" -gt 0 ]; then
  acli jira workitem search \
    --jql "project = $PROJECT_KEY AND status = Blocked" \
    --output table
else
  echo "None"
fi
```

### Team Velocity Tracking

```bash
#!/bin/bash
# team-velocity.sh - Track team velocity over time

PROJECT_KEY="$1"
WEEKS="${2:-4}"

echo "Team Velocity Report (Last $WEEKS weeks)"
echo "========================================"

for i in $(seq 0 $((WEEKS-1))); do
  WEEK_START=$(date -d "$((i*7+7)) days ago" +%Y-%m-%d)
  WEEK_END=$(date -d "$((i*7)) days ago" +%Y-%m-%d)

  COMPLETED=$(acli jira workitem search \
    --jql "project = $PROJECT_KEY AND status = Done AND resolved >= $WEEK_START AND resolved < $WEEK_END" \
    --output json | jq '.total')

  echo "Week of $WEEK_START: $COMPLETED issues"
done
```

## Onboarding New Team Members

### Onboarding Workflow

```bash
#!/bin/bash
# onboard-team-member.sh - Onboard new team member

NEW_MEMBER="$1"
PROJECT_KEY="$2"

echo "Onboarding: $NEW_MEMBER"
echo "====================="

# Create onboarding issues
ONBOARDING_ISSUE=$(acli jira workitem create \
  --project "$PROJECT_KEY" \
  --type "Task" \
  --summary "Onboarding: $NEW_MEMBER" \
  --description "Onboarding checklist for $NEW_MEMBER

## Access Setup
- [ ] Jira access granted
- [ ] Project permissions configured
- [ ] Team added to relevant boards

## Training
- [ ] Team processes reviewed
- [ ] Jira workflow explained
- [ ] First issue assigned

## First Tasks
Complete 2-3 beginner-friendly issues" \
  --assignee "$NEW_MEMBER" \
  --label "onboarding" \
  --output json | jq -r '.key')

echo "Onboarding issue created: $ONBOARDING_ISSUE"

# Create starter issues
STARTER=$(acli jira workitem create \
  --project "$PROJECT_KEY" \
  --type "Task" \
  --summary "Starter: Update team documentation" \
  --description "Update team documentation with any improvements you notice during onboarding." \
  --assignee "$NEW_MEMBER" \
  --label "good-first-issue" \
  --priority "Low" \
  --output json | jq -r '.key')

echo "Starter issue created: $STARTER"
echo ""
echo "Onboarding setup complete for $NEW_MEMBER"
```

## Common Team Workflows

### Workflow 1: Morning Team Sync

```bash
#!/bin/bash
# morning-sync.sh - Morning team synchronization

PROJECT_KEY="$1"
SPRINT_ID="$2"

echo "=== Morning Team Sync ==="
echo "Date: $(date +%Y-%m-%d)"
echo ""

# Critical issues
echo "🚨 Critical Issues:"
CRITICAL=$(acli jira workitem search \
  --jql "project = $PROJECT_KEY AND priority = Critical AND status != Done" \
  --output json | jq '.total')

if [ "$CRITICAL" -gt 0 ]; then
  acli jira workitem search \
    --jql "project = $PROJECT_KEY AND priority = Critical AND status != Done" \
    --output table
else
  echo "None"
fi
echo ""

# Blocked items
echo "🚫 Blocked:"
BLOCKED=$(acli jira workitem search \
  --jql "project = $PROJECT_KEY AND status = Blocked" \
  --output json | jq '.total')

if [ "$BLOCKED" -gt 0 ]; then
  acli jira workitem search \
    --jql "project = $PROJECT_KEY AND status = Blocked" \
    --output table
else
  echo "None"
fi
echo ""

# Sprint progress (if provided)
if [ -n "$SPRINT_ID" ]; then
  DATA=$(acli jira sprint list-workitems --sprint-id "$SPRINT_ID" --output json)
  TOTAL=$(echo "$DATA" | jq '.issues | length')
  DONE=$(echo "$DATA" | jq '[.issues[] | select(.fields.status.name == "Done")] | length')
  PERCENT=$(echo "scale=0; ($DONE * 100) / $TOTAL" | bc)

  echo "📊 Sprint Progress: $DONE/$TOTAL ($PERCENT%)"
fi
```

### Workflow 2: Issue Grooming Session

```bash
#!/bin/bash
# grooming-session.sh - Facilitate backlog grooming

PROJECT_KEY="$1"

echo "=== Backlog Grooming Session ==="
echo ""

# Unrefined issues
echo "Issues needing refinement:"
acli jira workitem search \
  --jql "project = $PROJECT_KEY AND status = 'To Do' AND (priority is EMPTY OR description is EMPTY)" \
  --output table
echo ""

# Old issues
echo "Stale issues (no updates in 90+ days):"
acli jira workitem search \
  --jql "project = $PROJECT_KEY AND status != Done AND updated < -90d" \
  --output table
echo ""

echo "Actions:"
echo "1. Refine/update incomplete issues"
echo "2. Close or archive stale issues"
echo "3. Prioritize refined issues"
```

### Workflow 3: End of Sprint Ceremony

```bash
#!/bin/bash
# sprint-close.sh - Sprint closing ceremony

SPRINT_ID="$1"
BOARD_ID="$2"

echo "=== Sprint Closing Ceremony ==="
echo "Sprint: $SPRINT_ID"
echo ""

# Sprint results
DATA=$(acli jira sprint list-workitems --sprint-id "$SPRINT_ID" --output json)
TOTAL=$(echo "$DATA" | jq '.issues | length')
DONE=$(echo "$DATA" | jq '[.issues[] | select(.fields.status.name == "Done")] | length')
INCOMPLETE=$(echo "$DATA" | jq '[.issues[] | select(.fields.status.name != "Done")] | length')

echo "## Sprint Results"
echo "- Total Issues: $TOTAL"
echo "- Completed: $DONE"
echo "- Incomplete: $INCOMPLETE"
echo "- Success Rate: $(echo "scale=0; ($DONE * 100) / $TOTAL" | bc)%"
echo ""

# What went well
echo "## Completed Issues"
echo "$DATA" | jq -r '.issues[] | select(.fields.status.name == "Done") | "✅ \(.key): \(.fields.summary)"'
echo ""

# Carry over
if [ "$INCOMPLETE" -gt 0 ]; then
  echo "## Carrying Over"
  echo "$DATA" | jq -r '.issues[] | select(.fields.status.name != "Done") | "⏭️  \(.key): \(.fields.summary) [\(.fields.status.name)]"'
  echo ""

  # Move to next sprint
  read -p "Move incomplete issues to next sprint? (yes/no): " MOVE
  if [ "$MOVE" == "yes" ]; then
    read -p "Next sprint ID: " NEXT_SPRINT
    echo "$DATA" | jq -r '.issues[] | select(.fields.status.name != "Done") | .key' | while read KEY; do
      acli jira workitem edit --key "$KEY" --label "sprint-$NEXT_SPRINT"
      acli jira workitem edit --key "$KEY" --remove-label "sprint-$SPRINT_ID"
    done
    echo "Issues moved to sprint $NEXT_SPRINT"
  fi
fi
```

## Tips and Best Practices

1. **Clear Ownership**: Assign all issues to team members
2. **Regular Triage**: Daily triage of new issues
3. **Sprint Discipline**: Stick to sprint commitments
4. **Communication**: Use Jira comments for async updates
5. **Velocity Tracking**: Monitor team velocity trends
6. **Workload Balance**: Regularly check team workload distribution
7. **Blocked Issues**: Address blockers immediately
8. **Automation**: Automate repetitive assignments and reports
9. **Documentation**: Document team processes in Jira
10. **Retrospectives**: Regular sprint retrospectives with data

## Quick Reference

```bash
# Sprint planning
acli jira sprint list-workitems --sprint-id <id>     # View sprint
acli jira workitem assign --key <key> --assignee <email>  # Assign work

# Daily operations
acli jira workitem search --jql "assignee = currentUser() AND status != Done"  # My work
acli jira workitem transition --key <key> --status Done  # Complete issue

# Team reporting
acli jira workitem search --jql "project = PROJ AND status = Done AND resolved >= -7d"  # Week's work
acli jira board list-sprints --board-id <id>  # Sprint list

# Communication
acli jira workitem comment --key <key> --body "Update text"  # Add comment
```

## Next Steps

- **Work Items**: See [WORKITEM.md](WORKITEM.md)
- **Projects**: See [PROJECT.md](PROJECT.md)
- **Sprints**: See [SPRINT.md](SPRINT.md)
- **Solo Development**: See [SOLO-DEV.md](SOLO-DEV.md)
