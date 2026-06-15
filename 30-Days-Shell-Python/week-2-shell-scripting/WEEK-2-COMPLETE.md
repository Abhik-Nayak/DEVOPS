# Week 2: Shell Scripting Deep Dive (Days 8–14)

A complete, single-file reference for Week 2 of the 30-day plan. By the end of this week you can write real, reusable automation scripts: branching logic, loops, functions, arrays, process control, scheduling, and network checks.

| Day | Topic |
|-----|-------|
| [Day 8](#day-8--conditionals) | Conditionals (`if`, `case`, test operators) |
| [Day 9](#day-9--loops) | Loops (`for`, `while`, `until`) |
| [Day 10](#day-10--functions--return-values) | Functions & return values |
| [Day 11](#day-11--arrays--string-manipulation) | Arrays & string manipulation |
| [Day 12](#day-12--process-management) | Process management |
| [Day 13](#day-13--scheduling--automation) | Scheduling & automation (`cron`, `at`) |
| [Day 14](#day-14--networking-commands) | Networking commands |

---

## Day 8 — Conditionals

### Goal
Make decisions in scripts using `if/else`, `test`, and `case`.

### How Bash evaluates conditions
Bash has no native booleans. Every command returns an **exit code**: `0` = success (true), non-zero = failure (false). `if` simply checks that exit code.

```bash
ls /etc/passwd      # exit 0 → true
echo $?             # 0
ls /nonexistent     # exit 2 → false
```

### `[ ]` vs `[[ ]]`

| Feature | `[ ]` (POSIX) | `[[ ]]` (Bash) |
|---------|---------------|----------------|
| Unquoted variable safety | No | Yes |
| Glob pattern matching | No | Yes |
| Regex (`=~`) | No | Yes |
| `&&` / `\|\|` inside | No | Yes |

**Rule:** use `[[ ]]` in bash scripts; reserve `[ ]` for portable POSIX `sh`.

### Operators

```bash
# Strings
[[ $a == $b ]]   [[ $a != $b ]]   [[ -z $s ]]   [[ -n $s ]]

# Numbers
-eq  -ne  -gt  -lt  -ge  -le

# Files
-f file   # regular file exists
-d dir    # directory exists
-e path   # exists (any type)
-r -w -x  # readable / writable / executable
-s file   # exists and non-empty
```

### if / elif / else

```bash
if [[ $num -gt 100 ]]; then
    echo "big"
elif [[ $num -gt 0 ]]; then
    echo "small"
else
    echo "zero or negative"
fi
```

### case

```bash
case $env in
    dev|development) echo "Development" ;;
    staging|stg)     echo "Staging"     ;;
    prod|production) echo "Production"  ;;
    *)               echo "Unknown: $env"; exit 1 ;;
esac
```

### Short-circuit one-liners

```bash
[[ -f .env ]] || { echo "ERROR: .env missing"; exit 1; }
[[ -d /var/log/app ]] || mkdir -p /var/log/app
```

> See [day-08-conditionals/README.md](day-08-conditionals/README.md) for 10 full exercises.

---

## Day 9 — Loops

### Goal
Repeat work over files, lines, numbers, and command output.

### `for` loops

```bash
# Over a list
for env in dev staging prod; do
    echo "Deploying to $env"
done

# Over files (use globs, not `ls`)
for file in /var/log/*.log; do
    echo "Rotating $file"
done

# C-style
for ((i = 1; i <= 5; i++)); do
    echo "Attempt $i"
done

# Over a range
for i in {1..10}; do echo "$i"; done
for i in {0..20..5}; do echo "$i"; done   # step of 5
```

### `while` loops

```bash
# Counter
count=0
while [[ $count -lt 5 ]]; do
    echo "count=$count"
    ((count++))
done

# Read a file line by line (the correct, safe idiom)
while IFS= read -r line; do
    echo "LINE: $line"
done < /etc/hosts

# Read command output via process substitution
while read -r user; do
    echo "User: $user"
done < <(cut -d: -f1 /etc/passwd)
```

> **Why `IFS= read -r`?** `IFS=` stops leading/trailing whitespace from being stripped, and `-r` stops backslashes from being interpreted. Always use this form for reading lines.

### `until` loops
Runs **until** the condition becomes true (the opposite of `while`).

```bash
# Wait for a service to come up
until curl -sf http://localhost:8080/health &>/dev/null; do
    echo "Waiting for service..."
    sleep 2
done
echo "Service is up"
```

### `break` and `continue`

```bash
for i in {1..10}; do
    [[ $i -eq 3 ]] && continue   # skip 3
    [[ $i -eq 7 ]] && break      # stop at 7
    echo "$i"
done
```

### Practice: rename `.txt` → `.bak`

```bash
#!/bin/bash
for f in *.txt; do
    [[ -e $f ]] || continue          # handle "no matches" case
    mv -- "$f" "${f%.txt}.bak"
    echo "Renamed $f"
done
```

---

## Day 10 — Functions & Return Values

### Goal
Organize code into reusable, testable functions.

### Defining and calling

```bash
greet() {
    echo "Hello, $1"
}
greet "Abhik"          # call with an argument
```

### Arguments

| Variable | Meaning |
|----------|---------|
| `$1`, `$2`, … | Positional arguments |
| `$@` | All arguments (each quoted separately) |
| `$*` | All arguments as a single word |
| `$#` | Number of arguments |
| `$0` | Script name |

```bash
sum() {
    local total=0
    for n in "$@"; do
        ((total += n))
    done
    echo "$total"
}
result=$(sum 3 5 8)    # capture output → 16
```

### Local variables
Always declare function-internal variables with `local` to avoid clobbering globals.

```bash
counter() {
    local count=0     # without `local`, this leaks to the global scope
    ((count++))
    echo "$count"
}
```

### Return codes vs output
- `return N` sets the **exit code** (0–255), not a value. Check it with `$?`.
- To return data, `echo` it and capture with `$(...)`.

```bash
is_valid_port() {
    local port=$1
    [[ $port =~ ^[0-9]+$ ]] && [[ $port -ge 1 && $port -le 65535 ]]
    # the last command's exit code becomes the return code
}

if is_valid_port 8080; then
    echo "valid"
fi
```

### A small logging library

```bash
#!/bin/bash
log()   { echo "[$(date '+%H:%M:%S')] $*"; }
info()  { log "INFO:  $*"; }
warn()  { log "WARN:  $*" >&2; }
error() { log "ERROR: $*" >&2; }
die()   { error "$*"; exit 1; }

require_cmd() {
    command -v "$1" &>/dev/null || die "Required command not found: $1"
}

require_cmd docker
info "Starting deployment"
```

---

## Day 11 — Arrays & String Manipulation

### Goal
Store collections and slice/transform text without external tools.

### Indexed arrays

```bash
servers=("web01" "web02" "db01")

echo "${servers[0]}"        # first element → web01
echo "${servers[@]}"        # all elements
echo "${#servers[@]}"       # count → 3
servers+=("cache01")        # append

for s in "${servers[@]}"; do
    echo "Pinging $s"
done
```

### Associative arrays (key/value)

```bash
declare -A config
config[host]="localhost"
config[port]=5432

echo "${config[host]}:${config[port]}"

for key in "${!config[@]}"; do      # ! gives the keys
    echo "$key = ${config[$key]}"
done
```

### String manipulation (parameter expansion)

```bash
s="deploy-prod-v2.tar.gz"

${#s}              # length → 17
${s:7}             # substring from index 7 → prod-v2.tar.gz
${s:7:4}           # 4 chars from index 7 → prod
${s%.tar.gz}       # remove shortest suffix → deploy-prod-v2
${s%%-*}           # remove longest suffix from first - → deploy
${s#*-}            # remove shortest prefix → prod-v2.tar.gz
${s##*-}           # remove longest prefix → v2.tar.gz
${s/prod/staging}  # replace first match
${s//-/_}          # replace ALL matches → deploy_prod_v2.tar.gz
${s^^}             # uppercase
${s,,}             # lowercase
${name:-default}   # use "default" if name is unset/empty
${name:=default}   # assign "default" if unset/empty
```

### Practice: ping a list of servers

```bash
#!/bin/bash
servers=("8.8.8.8" "1.1.1.1" "192.168.1.1")

for host in "${servers[@]}"; do
    if ping -c 1 -W 2 "$host" &>/dev/null; then
        echo "[UP]   $host"
    else
        echo "[DOWN] $host"
    fi
done
```

---

## Day 12 — Process Management

### Goal
Inspect, control, and signal running processes.

### Inspecting processes

```bash
ps aux                 # all processes, detailed
ps -ef                 # alternative full format
ps aux | grep nginx    # find a process
pgrep -a nginx         # PIDs (and command) matching a name
top                    # live view (q to quit)
htop                   # nicer interactive view (if installed)
```

### Signals & killing

| Signal | Number | Meaning |
|--------|--------|---------|
| `SIGTERM` | 15 | Polite stop (default for `kill`) |
| `SIGKILL` | 9 | Force kill (cannot be caught) |
| `SIGHUP` | 1 | Hang-up / reload config |
| `SIGINT` | 2 | Interrupt (Ctrl-C) |

```bash
kill 1234              # send SIGTERM to PID 1234
kill -9 1234           # force kill
kill -HUP 1234         # ask to reload
killall nginx          # kill all by name
pkill -f "python app"  # kill by command-line pattern
```

### Background jobs

```bash
long_task &            # run in background
jobs                   # list background jobs
fg %1                  # bring job 1 to foreground
bg %1                  # resume job 1 in background
nohup ./worker.sh &    # keep running after logout
disown                 # detach a job from the shell
```

### Trapping signals
Run cleanup code when the script is interrupted.

```bash
#!/bin/bash
tmpfile=$(mktemp)
cleanup() {
    echo "Cleaning up..."
    rm -f "$tmpfile"
}
trap cleanup EXIT INT TERM

echo "Working with $tmpfile"
sleep 30
```

### Practice: monitor and restart a process

```bash
#!/bin/bash
process="myapp"
command_to_run="./myapp.sh"

while true; do
    if ! pgrep -x "$process" &>/dev/null; then
        echo "$(date): $process is down — restarting"
        nohup $command_to_run &>/dev/null &
    fi
    sleep 10
done
```

---

## Day 13 — Scheduling & Automation

### Goal
Run scripts automatically on a schedule.

### Cron syntax
Five time fields followed by the command:

```
┌── minute (0–59)
│ ┌── hour (0–23)
│ │ ┌── day of month (1–31)
│ │ │ ┌── month (1–12)
│ │ │ │ ┌── day of week (0–7, 0 and 7 = Sunday)
│ │ │ │ │
* * * * *  command-to-run
```

| Schedule | Meaning |
|----------|---------|
| `0 2 * * *` | Every day at 02:00 |
| `*/15 * * * *` | Every 15 minutes |
| `0 9 * * 1-5` | 09:00 Mon–Fri |
| `0 0 1 * *` | Midnight on the 1st of each month |
| `@reboot` | Once at startup |
| `@daily` | Once a day (= `0 0 * * *`) |

### Managing crontab

```bash
crontab -e        # edit your crontab
crontab -l        # list current jobs
crontab -r        # remove all jobs (careful!)
```

### Cron gotchas
- Cron runs with a **minimal environment** — use absolute paths and set `PATH` at the top of the crontab.
- Redirect output or you won't see errors:

```cron
PATH=/usr/local/bin:/usr/bin:/bin
0 2 * * * /opt/scripts/backup.sh >> /var/log/backup.log 2>&1
```

### `at` — one-time scheduling

```bash
echo "/opt/scripts/notify.sh" | at 15:30
at now + 1 hour
atq               # list pending at-jobs
atrm 3            # remove at-job 3
```

### Practice: daily log cleanup

```bash
#!/bin/bash
# cleanup-logs.sh — delete logs older than 7 days
log_dir="/var/log/myapp"
find "$log_dir" -name "*.log" -type f -mtime +7 -delete
echo "$(date): cleaned logs older than 7 days" >> "$log_dir/cleanup.log"
```

```cron
# crontab entry — run daily at 03:00
0 3 * * * /opt/scripts/cleanup-logs.sh
```

---

## Day 14 — Networking Commands

### Goal
Test connectivity, transfer data, and troubleshoot network issues from scripts.

### Connectivity

```bash
ping -c 4 google.com           # send 4 packets
ping -c 1 -W 2 8.8.8.8         # 1 packet, 2s timeout (for scripts)
traceroute google.com          # show the route
```

### HTTP requests

```bash
curl https://api.example.com              # print response
curl -s https://api.example.com           # silent (no progress meter)
curl -I https://example.com               # headers only
curl -o file.zip https://.../file.zip     # save to file
curl -X POST -d '{"k":"v"}' -H "Content-Type: application/json" url

# Just the HTTP status code (great for health checks)
curl -s -o /dev/null -w "%{http_code}" https://example.com

wget https://example.com/file.zip          # simple download
wget -q -O - https://example.com           # quiet, to stdout
```

### DNS

```bash
dig example.com               # full DNS query
dig +short example.com        # just the IP
nslookup example.com          # simpler lookup
host example.com              # quick resolve
```

### Ports & sockets

```bash
ss -tuln                  # listening TCP/UDP ports (modern)
netstat -tuln             # same (older systems)
ss -tp | grep :443        # what's using port 443
```

### Interfaces

```bash
ip addr                   # show IP addresses (modern)
ip route                  # routing table
ifconfig                  # older equivalent
```

### Practice: URL health checker

```bash
#!/bin/bash
urls=(
    "https://google.com"
    "https://github.com"
    "https://example.invalid"
)

echo "=== URL Health Check $(date '+%F %T') ==="
for url in "${urls[@]}"; do
    code=$(curl -s -o /dev/null -w "%{http_code}" -m 5 "$url")
    if [[ $code == 200 ]]; then
        echo "[OK]   $url ($code)"
    else
        echo "[FAIL] $url ($code)"
    fi
done
```

---

## Week 2 Quick Reference

| Construct | Example |
|-----------|---------|
| Conditional | `if [[ -f f ]]; then ...; fi` |
| Multi-branch | `case $x in a) ;; *) ;; esac` |
| For loop | `for i in {1..5}; do ...; done` |
| While loop | `while [[ $n -lt 5 ]]; do ...; done` |
| Read lines | `while IFS= read -r l; do ...; done < file` |
| Until loop | `until cmd; do ...; done` |
| Function | `f() { local x=$1; echo "$x"; }` |
| Capture output | `out=$(f arg)` |
| Indexed array | `arr=(a b c); "${arr[@]}"; "${#arr[@]}"` |
| Assoc array | `declare -A m; m[k]=v; "${!m[@]}"` |
| Substring | `${s:2:3}` / strip: `${s%.ext}` |
| Replace | `${s/old/new}` / all: `${s//old/new}` |
| Default value | `${var:-default}` |
| Kill process | `kill -9 PID` / `pkill -f pat` |
| Background | `cmd &` / `nohup cmd &` |
| Trap cleanup | `trap cleanup EXIT INT TERM` |
| Cron edit | `crontab -e` (`* * * * * cmd`) |
| One-time job | `echo cmd \| at 15:30` |
| HTTP status | `curl -s -o /dev/null -w "%{http_code}" url` |
| DNS lookup | `dig +short host` |
| Listening ports | `ss -tuln` |

---

## Week 2 Checklist

- [ ] I can branch with `if/elif/else` and `case`
- [ ] I know `[[ ]]` vs `[ ]` and the test operators
- [ ] I can write `for`, `while`, and `until` loops
- [ ] I read files safely with `while IFS= read -r line`
- [ ] I write functions with `local` vars and capture their output
- [ ] I understand `return` codes vs echoed values
- [ ] I can use indexed and associative arrays
- [ ] I can slice and transform strings with parameter expansion
- [ ] I can inspect, signal, and background processes
- [ ] I can trap signals to clean up
- [ ] I can write cron and `at` schedules
- [ ] I can test connectivity and write a URL health checker

---

> **Next — Week 3 (Days 15–21):** Python Fundamentals — setup, control flow, data structures, functions, file handling, error handling, and a first real project.
