# Day 12: Process Management

## Goal
Learn to inspect running processes, send them signals, run jobs in the background, and trap signals to clean up. This is the foundation for writing daemons, monitors, and any script that manages other programs.

---

## Core Concepts

### What a Process Is

A process is a running instance of a program. Every process has:

- A **PID** (process ID) — a unique number.
- A **PPID** (parent PID) — who started it.
- An **owner** (the user it runs as).
- A **state** (running, sleeping, stopped, zombie).

The kernel manages processes; you interact with them by **sending signals**.

### Signals Are How You Talk to a Process

You don't "stop" a process directly — you send it a **signal** and it decides how to respond. `SIGTERM` politely asks it to shut down (it can clean up first); `SIGKILL` forcibly terminates it (it gets no chance to react).

> **Default to `SIGTERM`.** Reach for `SIGKILL` (`-9`) only when a process is truly stuck — it can leave temp files, locks, and corrupt state behind.

---

## Topics to Learn

### 1. Inspecting Processes

```bash
ps aux                 # every process: user, PID, CPU%, MEM%, command
ps -ef                 # alternative full-format listing
ps aux | grep nginx    # find processes by name (includes the grep itself)
ps -p 1234             # info for a specific PID
ps --ppid 1234         # children of PID 1234

pgrep nginx            # just the PIDs matching "nginx"
pgrep -a nginx         # PIDs plus the full command line
pgrep -u root sshd     # PIDs of sshd owned by root
```

### 2. Live Monitoring

```bash
top                    # interactive live view (press q to quit)
top -b -n 1            # batch mode: one snapshot (good for scripts)
htop                   # friendlier, colored, scrollable (if installed)

# Top 5 processes by memory
ps aux --sort=-%mem | head -6

# Top 5 by CPU
ps aux --sort=-%cpu | head -6
```

### 3. Signals

| Signal | Number | Default Action | Catchable? |
|--------|--------|----------------|------------|
| `SIGHUP` | 1 | terminate / reload | yes |
| `SIGINT` | 2 | terminate (Ctrl-C) | yes |
| `SIGKILL` | 9 | force kill | **no** |
| `SIGTERM` | 15 | terminate (polite) | yes |
| `SIGSTOP` | 19 | pause | **no** |
| `SIGCONT` | 18 | resume | yes |

```bash
kill 1234              # send SIGTERM (default)
kill -15 1234          # explicitly SIGTERM
kill -9 1234           # SIGKILL — last resort
kill -HUP 1234         # ask a daemon to reload its config
kill -l                # list all signal names

killall nginx          # signal ALL processes named nginx
pkill -f "python app.py"   # match against the full command line
pkill -u alice         # kill all of alice's processes
```

### 4. Background Jobs & Job Control

```bash
long_running_task &    # start in the background; prints [1] <PID>
jobs                   # list this shell's jobs
jobs -l                # include PIDs

fg %1                  # bring job 1 to the foreground
bg %1                  # resume a stopped job in the background

# Ctrl-Z suspends the foreground job (sends SIGTSTP), then:
bg                     # resume it in the background

kill %1                # signal a job by its job number
```

### 5. Surviving Logout: `nohup` and `disown`

```bash
nohup ./worker.sh &              # ignore SIGHUP; output goes to nohup.out
nohup ./worker.sh > worker.log 2>&1 &   # redirect output explicitly

./worker.sh &
disown                           # detach the most recent job from the shell
disown -a                        # detach all jobs
```

> Both let a process keep running after the terminal closes. `nohup` is set up *before* launch; `disown` is applied *after*.

### 6. Trapping Signals (Cleanup on Exit)

`trap` runs a command when the script receives a signal — essential for removing temp files or releasing locks.

```bash
#!/bin/bash
tmpfile=$(mktemp)

cleanup() {
    echo "Cleaning up $tmpfile"
    rm -f "$tmpfile"
}

# Run cleanup on normal exit, Ctrl-C, or termination
trap cleanup EXIT INT TERM

echo "Working with $tmpfile..."
sleep 30
echo "Done"      # cleanup runs automatically after this (via EXIT)
```

> `EXIT` is special: it fires on *any* exit (normal or signalled), so you usually only need `trap cleanup EXIT`.

### 7. Waiting on Background Processes

```bash
job1 &  pid1=$!         # $! is the PID of the last backgrounded process
job2 &  pid2=$!

wait "$pid1"            # block until job1 finishes
echo "job1 exited with $?"

wait                    # wait for ALL background jobs
```

### 8. Exit Codes and Process Status

```bash
some_command
echo "exited with $?"   # 0 = success

# Check if a process is alive (signal 0 tests existence without sending)
if kill -0 1234 2>/dev/null; then
    echo "PID 1234 is running"
fi
```

---

## Hands-On Exercises

### Exercise 1: Find a Process by Name

```bash
#!/bin/bash
name=${1:-bash}

pids=$(pgrep -a "$name")
if [[ -n $pids ]]; then
    echo "Processes matching '$name':"
    echo "$pids"
else
    echo "No process named '$name' is running"
fi
```

---

### Exercise 2: Top Memory Consumers

```bash
#!/bin/bash
count=${1:-5}
echo "Top $count processes by memory:"
ps aux --sort=-%mem | awk 'NR==1 || NR<='"$((count + 1))"' { printf "%-8s %5s%%  %s\n", $1, $4, $11 }'
```

---

### Exercise 3: Graceful Kill with Fallback
Try `SIGTERM` first; escalate to `SIGKILL` if the process won't die.

```bash
#!/bin/bash
pid=${1:?Usage: $0 <pid>}

if ! kill -0 "$pid" 2>/dev/null; then
    echo "PID $pid is not running"
    exit 1
fi

echo "Sending SIGTERM to $pid..."
kill -15 "$pid"

# Give it 5 seconds to exit cleanly
for i in {1..5}; do
    if ! kill -0 "$pid" 2>/dev/null; then
        echo "Process exited gracefully"
        exit 0
    fi
    sleep 1
done

echo "Still alive — sending SIGKILL"
kill -9 "$pid"
```

---

### Exercise 4: Run a Task in the Background and Wait

```bash
#!/bin/bash
echo "Starting two background tasks..."

(sleep 2; echo "Task A done") &
pid_a=$!

(sleep 3; echo "Task B done") &
pid_b=$!

echo "Waiting for both (PIDs $pid_a, $pid_b)..."
wait
echo "All tasks finished"
```

---

### Exercise 5: Cleanup with `trap`

```bash
#!/bin/bash
workdir=$(mktemp -d)

cleanup() {
    echo "Removing temp dir $workdir"
    rm -rf "$workdir"
}
trap cleanup EXIT

echo "Working in $workdir"
touch "$workdir/file1" "$workdir/file2"
ls -l "$workdir"
echo "Press Ctrl-C or wait..."
sleep 10
```

---

### Exercise 6: Check If a Service Process Is Running

```bash
#!/bin/bash
service=${1:-sshd}

if pgrep -x "$service" &>/dev/null; then
    echo "[RUNNING] $service (PIDs: $(pgrep -x "$service" | tr '\n' ' '))"
else
    echo "[STOPPED] $service"
    exit 1
fi
```

---

### Exercise 7: Count Processes per User

```bash
#!/bin/bash
echo "Process count by user:"
ps -eo user= | sort | uniq -c | sort -rn | head -10
```

---

### Exercise 8: Kill All Processes Matching a Pattern (Safely)
Show what would be killed, ask for confirmation, then kill.

```bash
#!/bin/bash
pattern=${1:?Usage: $0 <pattern>}

mapfile -t pids < <(pgrep -f "$pattern")

if (( ${#pids[@]} == 0 )); then
    echo "No processes match '$pattern'"
    exit 0
fi

echo "Found ${#pids[@]} process(es):"
pgrep -af "$pattern"

read -p "Kill these? [y/N]: " ans
if [[ $ans =~ ^[yY] ]]; then
    kill "${pids[@]}"
    echo "Sent SIGTERM to ${#pids[@]} process(es)"
else
    echo "Cancelled"
fi
```

---

### Exercise 9: Measure How Long a Command Takes

```bash
#!/bin/bash
echo "Running: $*"
start=$SECONDS         # bash built-in: seconds since shell start
"$@"                   # run the passed command
status=$?
duration=$((SECONDS - start))
echo "Finished in ${duration}s (exit code $status)"
exit $status
```

---

### Exercise 10: Challenge — Process Watchdog
Monitor a process and automatically restart it if it dies, with a max-restart limit and clean shutdown handling.

<details>
<summary>Click to reveal solution</summary>

```bash
#!/bin/bash
# watchdog.sh — keep a process alive, restart on crash
# Usage: ./watchdog.sh "<command to run>"

command_to_run=${1:?Usage: $0 "<command>"}
max_restarts=${2:-5}
check_interval=2

restarts=0
child_pid=""

# Clean shutdown: kill the child when the watchdog is told to stop
shutdown() {
    echo ""
    echo "Watchdog shutting down..."
    if [[ -n $child_pid ]] && kill -0 "$child_pid" 2>/dev/null; then
        echo "Stopping child PID $child_pid"
        kill -TERM "$child_pid" 2>/dev/null
        wait "$child_pid" 2>/dev/null
    fi
    exit 0
}
trap shutdown INT TERM

echo "Watchdog started for: $command_to_run"
echo "Max restarts: $max_restarts"
echo ""

while true; do
    echo "[$(date '+%T')] Starting process (restart #$restarts)..."
    $command_to_run &
    child_pid=$!
    echo "[$(date '+%T')] Running as PID $child_pid"

    # Wait for the child to exit, then inspect why
    wait "$child_pid"
    exit_code=$?
    echo "[$(date '+%T')] Process exited with code $exit_code"

    if (( exit_code == 0 )); then
        echo "Clean exit — watchdog stopping."
        break
    fi

    ((restarts++))
    if (( restarts > max_restarts )); then
        echo "ERROR: Exceeded $max_restarts restarts. Giving up."
        exit 1
    fi

    echo "Restarting in ${check_interval}s..."
    sleep "$check_interval"
done
```

> Test it with a flaky command, e.g.:
> `./watchdog.sh "bash -c 'sleep 3; exit 1'" 3`

</details>

---

## Quick Reference

| Command | What It Does |
|---------|-------------|
| `ps aux` | List all processes (detailed) |
| `pgrep -a name` | PIDs + command matching a name |
| `top` / `htop` | Live process monitor |
| `ps aux --sort=-%mem` | Sort by memory usage |
| `kill PID` | Send SIGTERM (polite stop) |
| `kill -9 PID` | Send SIGKILL (force) |
| `kill -HUP PID` | Reload config |
| `killall name` | Signal all by exact name |
| `pkill -f pattern` | Signal by command-line pattern |
| `cmd &` | Run in background |
| `jobs` | List shell jobs |
| `fg %1` / `bg %1` | Foreground / background a job |
| `nohup cmd &` | Survive logout |
| `disown` | Detach a job from the shell |
| `$!` | PID of last background process |
| `wait PID` | Block until a process exits |
| `kill -0 PID` | Test if a process exists |
| `trap cleanup EXIT` | Run cleanup on exit |

---

## Checklist

- [ ] I can list and search processes with `ps` and `pgrep`
- [ ] I understand PID, PPID, owner, and state
- [ ] I know the difference between SIGTERM and SIGKILL
- [ ] I can send signals with `kill`, `killall`, and `pkill`
- [ ] I can run jobs in the background and use `jobs`/`fg`/`bg`
- [ ] I can keep a process alive after logout with `nohup`
- [ ] I capture a background PID with `$!` and `wait` on it
- [ ] I can test whether a process exists with `kill -0`
- [ ] I use `trap` to clean up on exit
- [ ] I built a watchdog that restarts a crashed process

---

> **Tomorrow (Day 13)**: Scheduling & automation — `cron`, crontab syntax, `at` for one-time jobs, and the gotchas of the cron environment.
