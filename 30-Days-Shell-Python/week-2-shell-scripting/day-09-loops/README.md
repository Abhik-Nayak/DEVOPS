# Day 9: Loops

## Goal
Learn to repeat work in bash using `for`, `while`, and `until` loops — iterating over lists, files, numbers, and command output. Loops turn a one-off command into real automation.

---

## Core Concepts

### What a Loop Does

A loop runs a block of commands repeatedly. The three loop types differ in *how they decide to keep going*:

| Loop | Keeps running while... | Typical use |
|------|------------------------|-------------|
| `for` | there are more items in a list | iterate a known set (files, servers, numbers) |
| `while` | a condition is **true** | repeat until something changes |
| `until` | a condition is **false** | wait for something to become true |

All three rely on the same exit-code logic you learned on Day 8: `0` means true/success, non-zero means false/failure.

### The Golden Rule: Never Parse `ls`

A beginner reflex is `for f in $(ls *.txt)`. **Don't.** It breaks on filenames with spaces and is fragile. Bash expands globs directly — use them:

```bash
# WRONG — breaks on spaces, newlines, special characters
for f in $(ls *.txt); do ...; done

# RIGHT — bash expands the glob safely
for f in *.txt; do ...; done
```

---

## Topics to Learn

### 1. The `for` Loop

**Over a literal list:**

```bash
for env in dev staging prod; do
    echo "Deploying to $env"
done
```

**Over files (globbing):**

```bash
for file in /var/log/*.log; do
    echo "Found log: $file"
done
```

> **Empty-glob caveat:** if no file matches, bash leaves the pattern as a literal string (`*.log`). Guard against it:
> ```bash
> for file in *.log; do
>     [[ -e $file ]] || continue   # skip the unmatched literal
>     echo "$file"
> done
> ```

**C-style `for` (numeric):**

```bash
for ((i = 1; i <= 5; i++)); do
    echo "Attempt $i"
done
```

**Brace-expansion ranges:**

```bash
for i in {1..10}; do echo "$i"; done       # 1 to 10
for i in {0..20..5}; do echo "$i"; done     # 0,5,10,15,20 (step 5)
for letter in {a..e}; do echo "$letter"; done
```

**Over arguments:**

```bash
for arg in "$@"; do
    echo "Argument: $arg"
done
```

### 2. The `while` Loop

Runs as long as the condition stays true.

```bash
count=0
while [[ $count -lt 5 ]]; do
    echo "count = $count"
    ((count++))
done
```

**Reading a file line by line — the correct idiom:**

```bash
while IFS= read -r line; do
    echo "LINE: $line"
done < /etc/hosts
```

> **Why `IFS= read -r`?**
> - `IFS=` prevents leading/trailing whitespace from being trimmed.
> - `-r` stops backslashes from being interpreted as escapes.
>
> This is the single most-used loop pattern in real scripts. Memorize it.

**Reading command output (process substitution):**

```bash
while read -r user; do
    echo "User: $user"
done < <(cut -d: -f1 /etc/passwd)
```

> Using `cmd | while read ...` also works, but the loop runs in a **subshell**, so variables set inside it are lost afterward. Process substitution `< <(cmd)` avoids that trap.

**Infinite loop (with a break condition):**

```bash
while true; do
    echo "Polling..."
    check_something && break
    sleep 5
done
```

### 3. The `until` Loop

The mirror image of `while` — it runs **until** the condition becomes true.

```bash
# Wait for a service health endpoint to respond
until curl -sf http://localhost:8080/health &>/dev/null; do
    echo "Waiting for service to start..."
    sleep 2
done
echo "Service is up!"
```

`until cmd` is just shorthand for `while ! cmd`.

### 4. `break` and `continue`

| Keyword | Effect |
|---------|--------|
| `break` | exit the loop immediately |
| `continue` | skip to the next iteration |
| `break N` | break out of N nested loops |

```bash
for i in {1..10}; do
    [[ $i -eq 3 ]] && continue   # skip 3
    [[ $i -eq 7 ]] && break      # stop at 7
    echo "$i"
done
# prints: 1 2 4 5 6
```

### 5. Nested Loops

```bash
for env in dev prod; do
    for region in us eu; do
        echo "Target: $env-$region"
    done
done
```

### 6. Looping with a Counter and Step

```bash
# Retry with backoff
max_attempts=5
for ((attempt = 1; attempt <= max_attempts; attempt++)); do
    if some_command; then
        echo "Succeeded on attempt $attempt"
        break
    fi
    echo "Attempt $attempt failed, retrying in $((attempt * 2))s..."
    sleep $((attempt * 2))
done
```

---

## Hands-On Exercises

### Exercise 1: Count Down
Write a script that counts down from a given number to 1, then prints "Liftoff!".

```bash
#!/bin/bash
start=${1:-10}

if [[ ! $start =~ ^[0-9]+$ ]]; then
    echo "Usage: $0 <positive-number>"
    exit 1
fi

for ((i = start; i >= 1; i--)); do
    echo "$i"
    sleep 0.3
done
echo "Liftoff!"
```

---

### Exercise 2: Rename `.txt` Files to `.bak`
Iterate over all `.txt` files in the current directory and rename them.

```bash
#!/bin/bash
renamed=0

for f in *.txt; do
    [[ -e $f ]] || { echo "No .txt files found"; exit 0; }
    mv -- "$f" "${f%.txt}.bak"
    echo "Renamed: $f -> ${f%.txt}.bak"
    ((renamed++))
done

echo "Done. Renamed $renamed file(s)."
```

---

### Exercise 3: Sum a List of Numbers
Read numbers passed as arguments and print their total.

```bash
#!/bin/bash
if [[ $# -eq 0 ]]; then
    echo "Usage: $0 <num1> <num2> ..."
    exit 1
fi

total=0
for n in "$@"; do
    if [[ ! $n =~ ^-?[0-9]+$ ]]; then
        echo "Skipping non-number: $n"
        continue
    fi
    ((total += n))
done

echo "Total: $total"
```

---

### Exercise 4: Read a File Line by Line
Read a file and print each line with its line number (a `cat -n` clone).

```bash
#!/bin/bash
file=${1:-""}

if [[ ! -f $file ]]; then
    echo "Usage: $0 <existing-file>"
    exit 1
fi

n=0
while IFS= read -r line; do
    ((n++))
    printf "%4d  %s\n" "$n" "$line"
done < "$file"

echo "($n lines)"
```

---

### Exercise 5: Multiplication Table
Print a multiplication table using nested loops.

```bash
#!/bin/bash
size=${1:-9}

for ((i = 1; i <= size; i++)); do
    for ((j = 1; j <= size; j++)); do
        printf "%4d" "$((i * j))"
    done
    echo ""
done
```

---

### Exercise 6: Wait for a File to Appear
Use an `until` loop to poll for a file (e.g., a "ready" flag from another process).

```bash
#!/bin/bash
flag=${1:-"/tmp/ready.flag"}
timeout=${2:-30}
elapsed=0

echo "Waiting for $flag (timeout ${timeout}s)..."

until [[ -f $flag ]]; do
    if [[ $elapsed -ge $timeout ]]; then
        echo "TIMEOUT: $flag never appeared"
        exit 1
    fi
    sleep 1
    ((elapsed++))
done

echo "$flag appeared after ${elapsed}s"
```

---

### Exercise 7: Ping a List of Hosts
Loop over an array of hosts and report which are reachable.

```bash
#!/bin/bash
hosts=("8.8.8.8" "1.1.1.1" "192.168.1.1" "example.invalid")

up=0
down=0

for host in "${hosts[@]}"; do
    if ping -c 1 -W 2 "$host" &>/dev/null; then
        echo "[UP]   $host"
        ((up++))
    else
        echo "[DOWN] $host"
        ((down++))
    fi
done

echo ""
echo "Summary: $up up, $down down"
```

---

### Exercise 8: Retry with Backoff
Try a command up to N times, doubling the wait between attempts.

```bash
#!/bin/bash
max_attempts=5
url=${1:-"https://example.com"}

for ((attempt = 1; attempt <= max_attempts; attempt++)); do
    if curl -sf -m 5 "$url" &>/dev/null; then
        echo "Success on attempt $attempt"
        exit 0
    fi
    wait=$((2 ** (attempt - 1)))
    echo "Attempt $attempt failed. Retrying in ${wait}s..."
    sleep "$wait"
done

echo "All $max_attempts attempts failed."
exit 1
```

---

### Exercise 9: Batch Process Files in a Directory
Loop over files, skip non-matching ones, and report stats.

```bash
#!/bin/bash
dir=${1:-.}

if [[ ! -d $dir ]]; then
    echo "Not a directory: $dir"
    exit 1
fi

total_size=0
count=0

for file in "$dir"/*; do
    [[ -f $file ]] || continue        # skip subdirectories
    size=$(stat -c%s "$file" 2>/dev/null || echo 0)
    ((total_size += size))
    ((count++))
    printf "%-40s %8d bytes\n" "$(basename "$file")" "$size"
done

echo "-----"
echo "$count files, $total_size bytes total"
```

---

### Exercise 10: Challenge — Log File Monitor
Build a script that tails a log file and counts error/warning lines in real time, printing a running summary every N lines.

<details>
<summary>Click to reveal solution</summary>

```bash
#!/bin/bash
# log-monitor.sh — watch a log file and summarize severity counts
# Usage: ./log-monitor.sh <logfile> [report-every-N-lines]

logfile=${1:-""}
report_every=${2:-10}

if [[ -z $logfile ]]; then
    echo "Usage: $0 <logfile> [report-interval]"
    exit 1
fi

if [[ ! -f $logfile ]]; then
    echo "ERROR: file not found: $logfile"
    exit 1
fi

errors=0
warnings=0
info=0
lines=0

echo "Monitoring $logfile (Ctrl-C to stop)..."
echo ""

# tail -f follows the file as new lines are appended
tail -n 0 -f "$logfile" | while IFS= read -r line; do
    ((lines++))

    case $line in
        *ERROR*|*error*|*FATAL*)
            ((errors++))
            echo "[!] $line"
            ;;
        *WARN*|*warning*)
            ((warnings++))
            ;;
        *)
            ((info++))
            ;;
    esac

    if (( lines % report_every == 0 )); then
        echo "--- after $lines lines: $errors errors, $warnings warnings, $info info ---"
    fi
done
```

> **Note:** because `tail | while` runs the loop in a subshell, the counters
> reset if the pipe ends. For a long-running monitor that's fine. To keep the
> totals in the main shell, read via process substitution instead:
> `while ... done < <(tail -n 0 -f "$logfile")`.

</details>

---

## Quick Reference

| Syntax | What It Does |
|--------|-------------|
| `for x in a b c; do ... done` | Loop over a literal list |
| `for f in *.txt; do ... done` | Loop over files (glob) |
| `for ((i=0; i<5; i++)); do ... done` | C-style numeric loop |
| `for i in {1..10}; do ... done` | Loop over a range |
| `for i in {0..20..5}; do ... done` | Range with a step |
| `while [[ cond ]]; do ... done` | Loop while condition is true |
| `until [[ cond ]]; do ... done` | Loop until condition is true |
| `while IFS= read -r line; do ... done < file` | Read a file line by line |
| `while read -r x; do ... done < <(cmd)` | Read command output safely |
| `break` | Exit the loop |
| `continue` | Skip to next iteration |
| `break N` | Break out of N nested loops |
| `while true; do ...; done` | Infinite loop (needs `break`) |

---

## Checklist

- [ ] I can write a `for` loop over a list, files, and numeric ranges
- [ ] I know to glob (`*.txt`) instead of parsing `ls`
- [ ] I handle the empty-glob case with `[[ -e $f ]] || continue`
- [ ] I can write a `while` loop with a counter
- [ ] I read files line by line with `while IFS= read -r line`
- [ ] I understand why piping into `while` uses a subshell
- [ ] I can use `until` to wait for a condition
- [ ] I can use `break` and `continue` to control flow
- [ ] I can write nested loops
- [ ] I have built a retry-with-backoff loop

---

> **Tomorrow (Day 10)**: Functions & return values — defining reusable functions, passing arguments, local variables, and return codes.
