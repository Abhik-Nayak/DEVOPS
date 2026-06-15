# Day 13: Scheduling & Automation

## Goal
Learn to run scripts automatically on a schedule with `cron`, and one-time jobs with `at`. Scheduling is what turns a manual script into a hands-off automation — backups, cleanups, health checks, and reports that just happen.

---

## Core Concepts

### What `cron` Is

`cron` is a background daemon that wakes up every minute and runs any scheduled jobs whose time has come. Your personal list of jobs lives in a **crontab** ("cron table"). The daemon reads it and fires commands at the times you specify.

### `cron` vs `at`

| Tool | Use for |
|------|---------|
| `cron` | **Recurring** jobs — every day, every hour, every Monday |
| `at` | **One-time** jobs — "run this once at 3pm tomorrow" |

### The Cron Environment Is Minimal

The #1 reason cron jobs fail: cron runs with a stripped-down environment. `$PATH` is short, `$HOME` may differ, and there's no terminal. A script that works in your shell can silently fail under cron. **Use absolute paths and redirect output to a log.**

---

## Topics to Learn

### 1. Crontab Time Syntax

Five time fields, then the command:

```
 ┌───────────── minute        (0 - 59)
 │ ┌───────────── hour          (0 - 23)
 │ │ ┌───────────── day of month  (1 - 31)
 │ │ │ ┌───────────── month         (1 - 12)
 │ │ │ │ ┌───────────── day of week   (0 - 7; 0 and 7 = Sunday)
 │ │ │ │ │
 * * * * *  command to execute
```

| Symbol | Meaning | Example |
|--------|---------|---------|
| `*` | every value | `* * * * *` = every minute |
| `,` | list | `0,30 * * * *` = at :00 and :30 |
| `-` | range | `0 9-17 * * *` = every hour 9am–5pm |
| `/` | step | `*/15 * * * *` = every 15 minutes |

### 2. Common Schedules

| Cron expression | Runs |
|-----------------|------|
| `* * * * *` | every minute |
| `*/5 * * * *` | every 5 minutes |
| `0 * * * *` | every hour, on the hour |
| `0 2 * * *` | every day at 02:00 |
| `30 8 * * 1-5` | 08:30, Monday–Friday |
| `0 0 1 * *` | midnight on the 1st of each month |
| `0 0 * * 0` | midnight every Sunday |
| `0 */6 * * *` | every 6 hours |

### 3. Special Shortcuts

Cron also accepts named schedules instead of the five fields:

| Shortcut | Equivalent |
|----------|------------|
| `@reboot` | once, at startup |
| `@hourly` | `0 * * * *` |
| `@daily` / `@midnight` | `0 0 * * *` |
| `@weekly` | `0 0 * * 0` |
| `@monthly` | `0 0 1 * *` |
| `@yearly` | `0 0 1 1 *` |

```cron
@daily /opt/scripts/backup.sh
@reboot /opt/scripts/start-services.sh
```

### 4. Managing Your Crontab

```bash
crontab -e        # edit your crontab (opens $EDITOR)
crontab -l        # list current jobs
crontab -r        # remove ALL jobs (dangerous — no confirmation!)
crontab -l > backup.cron     # back up your crontab first
crontab backup.cron          # restore from a file
```

> **Tip:** always `crontab -l > ~/crontab.bak` before editing. `crontab -r` has no undo.

### 5. The Cron Environment Gotchas

```cron
# Set PATH and shell at the top of the crontab
SHELL=/bin/bash
PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin
MAILTO=admin@example.com

# Use ABSOLUTE paths — cron's working dir is your home, not the script's dir
0 2 * * * /opt/scripts/backup.sh

# ALWAYS redirect output so failures are visible
0 3 * * * /opt/scripts/cleanup.sh >> /var/log/cleanup.log 2>&1

# Silence a job entirely (only if you're sure)
*/10 * * * * /opt/scripts/poll.sh > /dev/null 2>&1
```

> Without redirection, cron tries to **email** any output to the job's owner. On most systems mail isn't configured, so the output vanishes and you never see the error.

### 6. System-Wide Cron

| Location | Purpose |
|----------|---------|
| `/etc/crontab` | system crontab (has an extra **user** field) |
| `/etc/cron.d/` | drop-in files for packages |
| `/etc/cron.daily/` | scripts run once a day |
| `/etc/cron.hourly/` | scripts run once an hour |
| `/etc/cron.weekly/`, `/etc/cron.monthly/` | weekly / monthly |

The system crontab format adds a user column:

```cron
# m h dom mon dow user  command
0 4 * * *         root  /opt/scripts/rotate-logs.sh
```

### 7. One-Time Jobs with `at`

```bash
echo "/opt/scripts/notify.sh" | at 15:30
at 15:30 -f /opt/scripts/notify.sh
at now + 1 hour
at 9am tomorrow
at 2:00 PM next friday

atq               # list pending at-jobs (queue)
atrm 3            # remove at-job number 3
at -c 3           # show the commands in job 3
```

### 8. Verifying Cron Ran

```bash
# Check the cron service is active
systemctl status cron      # Debian/Ubuntu
systemctl status crond     # RHEL/CentOS

# Cron logs (where available)
grep CRON /var/log/syslog          # Debian/Ubuntu
journalctl -u cron --since today   # systemd systems
```

---

## Hands-On Exercises

> Most of these produce **crontab entries** rather than standalone scripts. Test the scripts manually first, then add the cron line with `crontab -e`.

### Exercise 1: A Heartbeat Logger
A script that appends a timestamp, scheduled every minute.

```bash
#!/bin/bash
# heartbeat.sh
echo "$(date '+%F %T') heartbeat from $(hostname)" >> /tmp/heartbeat.log
```

```cron
# crontab -e
* * * * * /opt/scripts/heartbeat.sh
```

---

### Exercise 2: Daily Log Cleanup
Delete log files older than 7 days, every night at 3am.

```bash
#!/bin/bash
# cleanup-logs.sh
log_dir="/var/log/myapp"
deleted=$(find "$log_dir" -name "*.log" -type f -mtime +7 -print -delete | wc -l)
echo "$(date '+%F %T') deleted $deleted old log(s)" >> "$log_dir/cleanup.log"
```

```cron
0 3 * * * /opt/scripts/cleanup-logs.sh >> /var/log/myapp/cleanup.log 2>&1
```

---

### Exercise 3: Build Cron Expressions
For each requirement, write the cron expression (answers below).

1. Every weekday at 6:00 PM
2. Every 10 minutes
3. At 00:00 and 12:00 daily
4. First day of every month at 1:00 AM
5. Every Saturday and Sunday at 8:00 AM

<details>
<summary>Answers</summary>

```cron
0 18 * * 1-5      # 1. weekdays at 18:00
*/10 * * * *      # 2. every 10 minutes
0 0,12 * * *      # 3. midnight and noon
0 1 1 * *         # 4. 1st of month at 01:00
0 8 * * 6,0       # 5. weekends at 08:00
```

</details>

---

### Exercise 4: Database Backup with Rotation
Back up daily and keep only the last 7 backups.

```bash
#!/bin/bash
# backup-db.sh
backup_dir="/backups/db"
mkdir -p "$backup_dir"

stamp=$(date '+%Y%m%d-%H%M%S')
backup_file="$backup_dir/db-$stamp.sql.gz"

# Simulate a dump (replace with: pg_dump mydb | gzip > "$backup_file")
echo "-- backup $stamp" | gzip > "$backup_file"
echo "$(date '+%F %T') created $backup_file"

# Rotate: keep the 7 newest, delete the rest
ls -1t "$backup_dir"/db-*.sql.gz | tail -n +8 | xargs -r rm -f
echo "Kept $(ls -1 "$backup_dir"/db-*.sql.gz | wc -l) backup(s)"
```

```cron
0 2 * * * /opt/scripts/backup-db.sh >> /var/log/db-backup.log 2>&1
```

---

### Exercise 5: One-Time Reminder with `at`

```bash
# Schedule a reminder 30 minutes from now
echo 'echo "Stand-up meeting!" | wall' | at now + 30 minutes

# Verify
atq
```

---

### Exercise 6: Disk Space Alert
Check disk usage hourly and log a warning when over threshold.

```bash
#!/bin/bash
# disk-alert.sh
threshold=80
df -h --output=pcent,target | tail -n +2 | while read -r pct mount; do
    usage=${pct%\%}
    if (( usage >= threshold )); then
        echo "$(date '+%F %T') WARNING: $mount at ${usage}%" >> /var/log/disk-alert.log
    fi
done
```

```cron
0 * * * * /opt/scripts/disk-alert.sh
```

---

### Exercise 7: Weekly Report Email
Generate a summary every Monday morning.

```bash
#!/bin/bash
# weekly-report.sh
{
    echo "Weekly Report — $(date '+%F')"
    echo "Uptime:   $(uptime -p)"
    echo "Disk:"
    df -h | grep -v tmpfs
    echo "Top memory consumers:"
    ps aux --sort=-%mem | head -4
} > /tmp/weekly-report.txt

# To email: mail -s "Weekly Report" admin@example.com < /tmp/weekly-report.txt
cat /tmp/weekly-report.txt
```

```cron
0 8 * * 1 /opt/scripts/weekly-report.sh
```

---

### Exercise 8: Self-Logging Wrapper
A wrapper that logs start/end/duration of any cron job — useful for debugging.

```bash
#!/bin/bash
# run-logged.sh "<command>"
cmd=$*
log=/var/log/cron-jobs.log

echo "$(date '+%F %T') START: $cmd" >> "$log"
start=$SECONDS
eval "$cmd"
status=$?
echo "$(date '+%F %T') END  : $cmd (exit $status, $((SECONDS - start))s)" >> "$log"
exit $status
```

```cron
0 2 * * * /opt/scripts/run-logged.sh "/opt/scripts/backup.sh"
```

---

### Exercise 9: Run at Boot
Use `@reboot` to start something once when the machine boots.

```bash
#!/bin/bash
# on-boot.sh
sleep 30      # give the network a moment
echo "$(date '+%F %T') system booted, services starting" >> /var/log/boot-tasks.log
# start your app here...
```

```cron
@reboot /opt/scripts/on-boot.sh
```

---

### Exercise 10: Challenge — A Cron Job Manager
Build a script that installs, lists, and removes a named cron job idempotently (so re-running it doesn't create duplicates).

<details>
<summary>Click to reveal solution</summary>

```bash
#!/bin/bash
# cron-manager.sh — add/remove/list a tagged cron job without duplicates
# Usage:
#   ./cron-manager.sh add "0 2 * * *" "/opt/scripts/backup.sh" "nightly-backup"
#   ./cron-manager.sh remove "nightly-backup"
#   ./cron-manager.sh list

action=${1:-list}

# We tag each managed line with a comment marker so we can find it later
tag_marker() { echo "# managed:$1"; }

list_jobs() {
    echo "Current crontab:"
    crontab -l 2>/dev/null | grep -n "" || echo "  (empty)"
}

add_job() {
    local schedule=$1 command=$2 name=$3
    [[ -z $name ]] && { echo "ERROR: name required"; exit 1; }

    local marker; marker=$(tag_marker "$name")

    # Pull the existing crontab, strip any previous version of this job
    local current; current=$(crontab -l 2>/dev/null | grep -v "$marker")

    # Append the new job with its marker
    {
        echo "$current"
        echo "$schedule $command $marker"
    } | grep -v '^$' | crontab -

    echo "Installed job '$name': $schedule $command"
}

remove_job() {
    local name=$1
    local marker; marker=$(tag_marker "$name")

    if ! crontab -l 2>/dev/null | grep -q "$marker"; then
        echo "No job named '$name' found"
        return 1
    fi

    crontab -l 2>/dev/null | grep -v "$marker" | crontab -
    echo "Removed job '$name'"
}

case $action in
    add)    add_job "$2" "$3" "$4" ;;
    remove) remove_job "$2" ;;
    list)   list_jobs ;;
    *)
        echo "Usage:"
        echo "  $0 add '<schedule>' '<command>' '<name>'"
        echo "  $0 remove '<name>'"
        echo "  $0 list"
        exit 1
        ;;
esac
```

> **Idempotency trick:** every managed line ends with `# managed:<name>`.
> Adding strips any line with that marker before re-adding, so running `add`
> twice never duplicates the job.

</details>

---

## Quick Reference

| Item | Value |
|------|-------|
| Crontab fields | `min hour day-of-month month day-of-week command` |
| Edit crontab | `crontab -e` |
| List crontab | `crontab -l` |
| Remove all | `crontab -r` (careful!) |
| Every minute | `* * * * *` |
| Every 15 min | `*/15 * * * *` |
| Daily at 2am | `0 2 * * *` |
| Weekdays 9–5 | `0 9-17 * * 1-5` |
| Shortcuts | `@reboot @daily @hourly @weekly @monthly` |
| One-time job | `echo cmd \| at 15:30` |
| List at-jobs | `atq` |
| Remove at-job | `atrm <n>` |
| Redirect output | `cmd >> /var/log/job.log 2>&1` |
| Cron logs | `grep CRON /var/log/syslog` |

---

## Checklist

- [ ] I can read and write the five-field cron syntax
- [ ] I know `*`, `,`, `-`, and `/` in cron fields
- [ ] I can use `@daily`, `@reboot`, and other shortcuts
- [ ] I can edit, list, and back up my crontab
- [ ] I understand cron's minimal environment (PATH, no terminal)
- [ ] I always use absolute paths in cron jobs
- [ ] I redirect job output to a log file
- [ ] I can schedule a one-time job with `at`
- [ ] I can verify cron ran via logs
- [ ] I built an idempotent cron job manager

---

> **Tomorrow (Day 14)**: Networking commands — `ping`, `curl`, `wget`, `dig`, `ss`, and writing a URL health-check script.
