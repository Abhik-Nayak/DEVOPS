# Week 1 Cheatsheet — Linux & Bash in the Real World

> Stop memorizing commands. Learn the patterns DevOps engineers actually use daily.

---

## Day 1 — Filesystem Navigation

**The only paths you'll touch 90% of the time:**

| Path | What's there | When you'll use it |
|------|-------------|-------------------|
| `/etc/` | All config files | Editing nginx, ssh, cron configs |
| `/var/log/` | All logs | Debugging anything in production |
| `/home/user/` | Your stuff | Scripts, projects, keys |
| `/tmp/` | Throwaway files | Temp downloads, build artifacts |
| `/opt/` | Third-party apps | Where you install custom software |

**Commands you'll use every single day:**

```bash
pwd                     # "Where am I right now?"
ls -la                  # Show everything including hidden files + permissions
cd -                    # Jump back to previous directory (huge timesaver)
mkdir -p app/{src,config,logs}   # Create entire project structure in one shot
```

**Real scenario — SSH into a new server for the first time:**

```bash
whoami                          # Confirm which user you logged in as
hostname                        # Confirm you're on the right server
uname -a                        # Check OS and kernel version
ls -la /var/log/                # See what logs exist
ls -la /etc/nginx/              # Check if nginx is installed/configured
df -h                           # Check disk space
```

---

## Day 2 — File Operations

**The daily toolkit:**

```bash
# Viewing files
cat file.txt              # Small files only
less file.txt             # Large files — scroll with arrows, q to quit
head -20 file.txt         # Quick peek at top
tail -20 file.txt         # Quick peek at bottom
tail -f /var/log/app.log  # LIVE log monitoring (Ctrl+C to stop)
```

**Real scenario — Deploy a new config file safely:**

```bash
# NEVER overwrite directly. Always backup first.
cp /etc/nginx/nginx.conf /etc/nginx/nginx.conf.bak.$(date +%Y%m%d)
# Now edit the config
vim /etc/nginx/nginx.conf
# If something breaks, restore instantly
cp /etc/nginx/nginx.conf.bak.20260609 /etc/nginx/nginx.conf
```

**Real scenario — Monitor application logs during deployment:**

```bash
# Terminal 1: Watch app logs live
tail -f /var/log/app.log

# Terminal 2: Deploy your app
./deploy.sh

# You'll see errors appear in real-time in Terminal 1
```

**Real scenario — Symlinks for zero-downtime deploys:**

```bash
# Your app lives at /opt/myapp/current (a symlink)
ls -la /opt/myapp/current  # -> /opt/myapp/releases/v1.2.0

# Deploy new version
cp -r new-release /opt/myapp/releases/v1.3.0
ln -sfn /opt/myapp/releases/v1.3.0 /opt/myapp/current

# Rollback? Just repoint the symlink
ln -sfn /opt/myapp/releases/v1.2.0 /opt/myapp/current
```

---

## Day 3 — Permissions

**Stop memorizing numbers. Learn these 4 patterns:**

| Permission | Number | Use for |
|-----------|--------|---------|
| `rwxr-xr-x` | `755` | Scripts, directories, executables |
| `rw-r--r--` | `644` | Config files, documentation, regular files |
| `rw-------` | `600` | SSH keys, .env files, secrets, passwords |
| `rwx------` | `700` | Private directories like `~/.ssh/` |

**Real scenario — SSH key not working ("Permission denied"):**

```bash
# This is the #1 reason SSH fails for beginners
ls -la ~/.ssh/
# If your key shows anything other than 600, SSH will refuse it

chmod 600 ~/.ssh/id_rsa          # Private key — owner read/write only
chmod 644 ~/.ssh/id_rsa.pub      # Public key — anyone can read
chmod 700 ~/.ssh/                 # Directory — only you can enter
```

**Real scenario — Script won't run ("Permission denied"):**

```bash
# You wrote a script but can't execute it
./deploy.sh
# bash: ./deploy.sh: Permission denied

chmod +x deploy.sh    # Add execute permission
./deploy.sh           # Now it works
```

**Real scenario — Secure a .env file on a server:**

```bash
chmod 600 .env                    # Only owner can read/write
chown appuser:appuser .env        # Make sure the right user owns it
ls -la .env
# -rw------- 1 appuser appuser 256 Jun 09 .env
```

---

## Day 4 — Text Processing (grep, cut, sort, uniq, wc)

**These 5 commands handle 80% of log analysis:**

```bash
grep "ERROR" app.log                  # Find all errors
grep -i "error" app.log               # Case-insensitive search
grep -c "ERROR" app.log               # Count errors (just the number)
grep -v "DEBUG" app.log               # Show everything EXCEPT debug lines
grep -r "TODO" ./src/                 # Search recursively in a directory
```

**Real scenario — Someone reports the site is slow. Investigate:**

```bash
# Step 1: How many errors in the last hour?
grep "ERROR" /var/log/app.log | tail -100 | wc -l

# Step 2: What types of errors?
grep "ERROR" /var/log/app.log | cut -d '[' -f 2 | cut -d ']' -f 1 | sort | uniq -c | sort -rn
#     45 DatabaseError
#     12 TimeoutError
#      3 AuthError
# Database errors are the issue!

# Step 3: Which IPs are hitting us the most?
cut -d ' ' -f 1 /var/log/access.log | sort | uniq -c | sort -rn | head -5
#   1523 192.168.1.100    <- possible bot/attack
#    342 10.0.0.50
#    201 172.16.0.1

# Step 4: What is that suspicious IP doing?
grep "192.168.1.100" /var/log/access.log | tail -20
```

**Real scenario — Quick CSV analysis without Excel:**

```bash
# employees.csv: name,department,salary,location

# How many people per department?
cut -d ',' -f 2 employees.csv | tail -n +2 | sort | uniq -c | sort -rn

# Who's in Engineering?
grep "Engineering" employees.csv

# How many total employees?
tail -n +2 employees.csv | wc -l
```

**The pipe pattern to memorize:**

```
SEARCH → EXTRACT → SORT → COUNT → SORT BY COUNT
grep   → cut     → sort → uniq -c → sort -rn
```

---

## Day 5 — Text Processing (sed, awk)

**sed — Find and replace in files:**

```bash
# Replace a string in a file (in-place)
sed -i 's/old-value/new-value/g' config.conf

# Comment out a line
sed -i 's/^debug=true/#debug=true/' config.conf

# Uncomment a line
sed -i 's/^#listen_port/listen_port/' config.conf

# Delete blank lines
sed -i '/^$/d' file.txt

# Delete lines containing a pattern
sed -i '/DEPRECATED/d' config.conf
```

**Real scenario — Update config across multiple servers:**

```bash
# Change the database host in your app config
sed -i 's/DB_HOST=old-db.internal/DB_HOST=new-db.internal/g' /etc/app/config.env

# Switch from HTTP to HTTPS
sed -i 's|http://api.example.com|https://api.example.com|g' config.yaml

# Disable debug mode for production
sed -i 's/DEBUG=true/DEBUG=false/g' .env
```

**awk — Column-based data processing:**

```bash
# Print specific columns (space-separated by default)
awk '{print $1, $4}' access.log

# CSV: Print name and salary (columns 1 and 3)
awk -F ',' '{print $1, $3}' employees.csv

# Filter rows: Show only errors
awk '/ERROR/' app.log

# Calculate: Sum a column of numbers
awk '{sum += $1} END {print sum}' numbers.txt

# Skip header row
awk -F ',' 'NR > 1 {print $1, $3}' data.csv
```

**Real scenario — Quick sales/metrics report from CSV:**

```bash
# sales.csv: product,quantity,price,region

# Total revenue per region
awk -F ',' 'NR>1 {rev[$4] += ($2 * $3)} END {for (r in rev) printf "%-10s $%.2f\n", r, rev[r]}' sales.csv

# Average response time from logs
awk '{sum += $NF; count++} END {print "Average:", sum/count, "ms"}' response-times.log
```

**When to use which:**

| Task | Tool |
|------|------|
| Find lines matching a pattern | `grep` |
| Extract a column from delimited data | `cut` or `awk` |
| Find-and-replace text in files | `sed` |
| Calculations on columns | `awk` |
| Count occurrences | `sort \| uniq -c` |

---

## Day 6 — I/O Redirection & Pipes

**The 6 redirections you actually need:**

```bash
command > file.txt          # Save output to file (overwrites)
command >> file.txt         # Append output to file
command 2> errors.txt       # Save only errors to file
command &> all-output.txt   # Save everything (output + errors)
command > /dev/null 2>&1    # Silence everything (discard all output)
command | tee file.txt      # Save to file AND show on screen
```

**Real scenario — Run a deployment and capture everything:**

```bash
# Save output and errors to separate files
./deploy.sh > deploy-output.log 2> deploy-errors.log

# Review what happened
cat deploy-errors.log    # Check if anything went wrong
cat deploy-output.log    # See the full output
```

**Real scenario — Build a log analysis pipeline:**

```bash
# Merge multiple log files, extract errors, save report, and count
cat /var/log/app-*.log \
  | grep "ERROR" \
  | awk '{print $1, $2, $NF}' \
  | tee error-report.txt \
  | wc -l
# Output: 47 (and the 47 lines are saved in error-report.txt)
```

**Real scenario — Create config files from scripts (here document):**

```bash
cat <<EOF > /etc/nginx/conf.d/myapp.conf
server {
    listen 80;
    server_name myapp.example.com;
    
    location / {
        proxy_pass http://localhost:3000;
    }
}
EOF
```

**Real scenario — Cron job that shouldn't spam you:**

```bash
# In crontab — run backup silently, only email on errors
0 2 * * * /opt/scripts/backup.sh > /dev/null 2>> /var/log/backup-errors.log
```

---

## Day 7 — Shell Scripting Basics

**Every script starts with:**

```bash
#!/bin/bash
```

**Variables:**

```bash
NAME="production"                    # No spaces around =
echo "Deploying to $NAME"           # Double quotes to use variables
echo "Backup: ${NAME}_backup"       # Braces when next to other text
TODAY=$(date +%Y-%m-%d)             # Capture command output
FILE_COUNT=$(ls | wc -l)            # Store a count
```

**Arguments — Make scripts reusable:**

```bash
#!/bin/bash
# Usage: ./deploy.sh staging v1.2.0

ENV=$1       # First argument
VERSION=$2   # Second argument

if [ $# -lt 2 ]; then
    echo "Usage: $0 <environment> <version>"
    exit 1
fi

echo "Deploying $VERSION to $ENV"
```

**Exit codes — How scripts communicate success/failure:**

```bash
#!/bin/bash
# exit 0 = success, exit 1 = failure

if ! command -v docker &> /dev/null; then
    echo "Docker is not installed"
    exit 1
fi

echo "Docker is ready"
exit 0
```

```bash
# Check if previous command succeeded
./health-check.sh
if [ $? -eq 0 ]; then
    echo "All good"
else
    echo "Something failed"
fi
```

**Real scenario — Server health check script:**

```bash
#!/bin/bash
# Quick health check — run this after deployments

ERRORS=0

# Check disk space
DISK_USAGE=$(df / | awk 'NR==2 {print $5}' | tr -d '%')
if [ "$DISK_USAGE" -gt 80 ]; then
    echo "WARN: Disk usage at ${DISK_USAGE}%"
    ERRORS=$((ERRORS + 1))
else
    echo "OK: Disk usage at ${DISK_USAGE}%"
fi

# Check if app is running
if pgrep -x "node" > /dev/null; then
    echo "OK: App process is running"
else
    echo "FAIL: App process not found"
    ERRORS=$((ERRORS + 1))
fi

# Check if port is responding
if curl -s --max-time 5 http://localhost:3000/health > /dev/null; then
    echo "OK: App responding on port 3000"
else
    echo "FAIL: App not responding"
    ERRORS=$((ERRORS + 1))
fi

# Exit with appropriate code
if [ $ERRORS -gt 0 ]; then
    echo "Health check: $ERRORS issue(s) found"
    exit 1
else
    echo "Health check: All clear"
    exit 0
fi
```

---

## Quick Reference — The 20 Commands You'll Use Daily

| # | Command | What it does | Example |
|---|---------|-------------|---------|
| 1 | `ls -la` | List all files with details | `ls -la /etc/nginx/` |
| 2 | `cd` | Navigate | `cd /var/log` |
| 3 | `cat` | View small files | `cat .env` |
| 4 | `tail -f` | Live log monitoring | `tail -f app.log` |
| 5 | `cp` | Copy (always backup first!) | `cp config.conf config.conf.bak` |
| 6 | `mv` | Move or rename | `mv old.log archive/` |
| 7 | `chmod` | Fix permissions | `chmod 600 .env` |
| 8 | `grep` | Search for text | `grep "ERROR" app.log` |
| 9 | `cut` | Extract columns | `cut -d ',' -f 2 data.csv` |
| 10 | `sort` | Sort lines | `sort -rn counts.txt` |
| 11 | `uniq -c` | Count duplicates | `sort file \| uniq -c` |
| 12 | `wc -l` | Count lines | `wc -l access.log` |
| 13 | `sed` | Find/replace in files | `sed -i 's/old/new/g' file` |
| 14 | `awk` | Column processing | `awk '{print $1}' log` |
| 15 | `head` / `tail` | View start/end of file | `head -20 file.txt` |
| 16 | `\|` | Pipe commands together | `grep ERR log \| wc -l` |
| 17 | `>` / `>>` | Redirect output | `echo "done" >> log.txt` |
| 18 | `tee` | Save and pass through | `cmd \| tee output.txt` |
| 19 | `chmod +x` | Make script executable | `chmod +x deploy.sh` |
| 20 | `$()` | Capture command output | `TODAY=$(date +%F)` |

---

## Hands-On Practice — Real Incident Simulation

Copy-paste this into your terminal and investigate:

```bash
# Generate a fake production log
cat <<'EOF' > /tmp/incident.log
2026-06-09 10:01:23 [INFO] app-server-01 Request processed in 45ms
2026-06-09 10:01:24 [INFO] app-server-02 Request processed in 52ms
2026-06-09 10:01:25 [ERROR] app-server-01 Database connection timeout after 5000ms
2026-06-09 10:01:26 [ERROR] app-server-01 Database connection timeout after 5000ms
2026-06-09 10:01:27 [WARN] app-server-02 Slow query detected: 3200ms
2026-06-09 10:01:28 [ERROR] app-server-01 Database connection pool exhausted
2026-06-09 10:01:29 [ERROR] app-server-02 Database connection timeout after 5000ms
2026-06-09 10:01:30 [INFO] app-server-03 Request processed in 41ms
2026-06-09 10:01:31 [ERROR] app-server-01 HTTP 503 returned to client 192.168.1.50
2026-06-09 10:01:32 [ERROR] app-server-02 HTTP 503 returned to client 10.0.0.22
2026-06-09 10:01:33 [WARN] app-server-01 Memory usage at 87%
2026-06-09 10:01:34 [ERROR] app-server-01 Database connection timeout after 5000ms
2026-06-09 10:01:35 [INFO] app-server-03 Request processed in 39ms
2026-06-09 10:01:36 [ERROR] app-server-02 HTTP 503 returned to client 172.16.0.5
2026-06-09 10:01:37 [CRITICAL] app-server-01 Out of memory - killing process
2026-06-09 10:01:38 [ERROR] app-server-01 Process terminated unexpectedly
2026-06-09 10:01:39 [INFO] app-server-02 Request processed in 1250ms
2026-06-09 10:01:40 [INFO] app-server-03 Request processed in 44ms
EOF
```

**Now investigate — try each one yourself:**

```bash
# 1. How many errors total?
grep -c "ERROR" /tmp/incident.log

# 2. Which server had the most errors?
grep "ERROR" /tmp/incident.log | awk '{print $4}' | sort | uniq -c | sort -rn

# 3. What types of errors occurred?
grep "ERROR" /tmp/incident.log | sed 's/.*ERROR] [^ ]* //' | sort | uniq -c | sort -rn

# 4. Were any clients affected? Which IPs?
grep "503" /tmp/incident.log | grep -oE '[0-9]+\.[0-9]+\.[0-9]+\.[0-9]+' | sort -u

# 5. What was the timeline? (first error to last)
grep "ERROR\|CRITICAL" /tmp/incident.log | head -1
grep "ERROR\|CRITICAL" /tmp/incident.log | tail -1

# 6. Generate a one-line incident summary
echo "Incident: $(grep -c 'ERROR\|CRITICAL' /tmp/incident.log) errors across $(grep 'ERROR\|CRITICAL' /tmp/incident.log | awk '{print $4}' | sort -u | wc -l) servers from $(grep 'ERROR' /tmp/incident.log | head -1 | awk '{print $2}') to $(grep 'ERROR\|CRITICAL' /tmp/incident.log | tail -1 | awk '{print $2}')"
```

---

## The Mental Model

Week 1 boils down to one idea:

```
Small tools + Pipes = Powerful automation
```

```
grep → finds lines       |
cut  → extracts columns  |  Chain these with pipes (|)
sort → orders data       |  to answer any question
uniq → counts duplicates |  about your logs/data
sed  → transforms text   |
awk  → processes columns |
```

You don't need to memorize every flag. You need to know:
1. **Which tool** does the job (the table above)
2. **Pipes** connect them together
3. `man command` or `command --help` gives you the flags

That's it. Everything else is practice.
