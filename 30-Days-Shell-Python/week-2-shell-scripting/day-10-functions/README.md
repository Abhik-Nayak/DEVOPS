# Day 10: Functions & Return Values

## Goal
Learn to organize bash code into reusable functions — passing arguments, using local variables, returning exit codes, and capturing output. Functions are how you stop copy-pasting and start building real tooling.

---

## Core Concepts

### Why Functions Matter

Without functions, scripts become long walls of repeated code. A function lets you name a block of logic, call it from anywhere, and change it in one place. In DevOps scripts, functions typically become your logging, validation, and "do one thing" helpers.

### Functions Return Exit Codes, Not Values

This is the concept that confuses everyone coming from other languages. In bash:

- `return N` sets the **exit code** (0–255). It does **not** return data.
- To return *data*, you `echo` it and capture it with `$(...)`.

```bash
# This does NOT return 16 as a value:
add() { return $(($1 + $2)); }   # WRONG idea — return is for status

# This is how you "return" a value:
add() { echo $(($1 + $2)); }
result=$(add 3 5)                # result = 8
```

Think of `return` as "did it succeed?" and `echo` as "here's the answer."

---

## Topics to Learn

### 1. Defining and Calling Functions

Two equivalent syntaxes:

```bash
# Preferred, portable form
greet() {
    echo "Hello, $1"
}

# Alternative (bash keyword)
function greet {
    echo "Hello, $1"
}

greet "Abhik"      # call — no parentheses, just the name + args
```

> A function must be **defined before** it is called. Define helpers near the top of your script.

### 2. Arguments

Inside a function, arguments work just like script arguments:

| Variable | Meaning |
|----------|---------|
| `$1`, `$2`, … | Positional arguments |
| `$@` | All arguments, each individually quoted |
| `$*` | All arguments as one string |
| `$#` | Number of arguments |
| `$0` | Script name (not the function name) |

```bash
describe() {
    echo "Function got $# argument(s)"
    for a in "$@"; do
        echo "  - $a"
    done
}
describe one "two words" three
```

> **Always quote `"$@"`** when forwarding arguments — it preserves spaces correctly.

### 3. Local Variables

By default, variables in a function are **global**. Use `local` to scope them to the function and avoid clobbering outer variables.

```bash
name="global"

bad() { name="changed"; }       # overwrites the global!
good() { local name="safe"; }   # stays inside the function

bad;  echo "$name"   # changed
good; echo "$name"   # changed (still — good didn't touch global)
```

> **Rule:** declare every function-internal variable with `local`. This is the #1 source of action-at-a-distance bugs in bash.

### 4. Return Codes and `$?`

```bash
is_even() {
    (( $1 % 2 == 0 ))    # exit code of (( )): 0 if true, 1 if false
}

if is_even 4; then
    echo "even"
fi

is_even 7
echo "exit code: $?"     # 1
```

The exit code of a function is the exit code of its **last command** unless you use an explicit `return`.

### 5. Capturing Output

```bash
get_timestamp() {
    date '+%Y-%m-%d %H:%M:%S'
}

now=$(get_timestamp)
echo "Logged at: $now"
```

> **Gotcha:** command substitution `$(...)` runs in a subshell. Any variable set *inside* the function still reaches the caller via `echo`, but side effects (like setting globals) are lost when captured this way.

### 6. Combining Output and Status

A common, robust pattern: echo the result, return a status, and let the caller decide.

```bash
validate_port() {
    local port=$1
    if [[ ! $port =~ ^[0-9]+$ ]]; then
        echo "not a number"
        return 1
    fi
    if (( port < 1 || port > 65535 )); then
        echo "out of range"
        return 2
    fi
    echo "$port"
    return 0
}

if result=$(validate_port 8080); then
    echo "Valid port: $result"
else
    echo "Invalid: $result (code $?)"
fi
```

### 7. Functions Calling Functions

```bash
log()  { echo "[$(date '+%T')] $*"; }
info() { log "INFO: $*"; }
warn() { log "WARN: $*" >&2; }

info "Starting up"
warn "Disk getting full"
```

---

## Hands-On Exercises

### Exercise 1: Greeting Function
Write a function that greets a user, defaulting to "World" if no name is given.

```bash
#!/bin/bash
greet() {
    local name=${1:-World}
    echo "Hello, $name!"
}

greet
greet "Abhik"
```

---

### Exercise 2: Sum Any Number of Arguments

```bash
#!/bin/bash
sum() {
    local total=0
    for n in "$@"; do
        ((total += n))
    done
    echo "$total"
}

echo "Sum: $(sum 1 2 3 4 5)"   # 15
```

---

### Exercise 3: Min and Max

```bash
#!/bin/bash
max() {
    local m=$1
    shift
    for n in "$@"; do
        (( n > m )) && m=$n
    done
    echo "$m"
}

echo "Max: $(max 3 9 1 7 4)"   # 9
```

---

### Exercise 4: Input Validation Function
Return a status code based on whether input is a valid email-ish string.

```bash
#!/bin/bash
is_email() {
    [[ $1 =~ ^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$ ]]
}

for addr in "user@example.com" "not-an-email" "a@b.co"; do
    if is_email "$addr"; then
        echo "VALID:   $addr"
    else
        echo "INVALID: $addr"
    fi
done
```

---

### Exercise 5: A Logging Library
Build reusable logging functions with severity levels and colored output.

```bash
#!/bin/bash
log()   { echo "[$(date '+%H:%M:%S')] $*"; }
info()  { log "INFO:  $*"; }
warn()  { log "WARN:  $*" >&2; }
error() { log "ERROR: $*" >&2; }
die()   { error "$*"; exit 1; }

info "Service starting"
warn "Config file missing, using defaults"
error "Could not connect to database"
```

---

### Exercise 6: Guard Clauses with `die`
Use a helper that exits with a message when a precondition fails.

```bash
#!/bin/bash
die() { echo "ERROR: $*" >&2; exit 1; }

require_cmd() {
    command -v "$1" &>/dev/null || die "Required command not installed: $1"
}

require_file() {
    [[ -f $1 ]] || die "Required file not found: $1"
}

require_cmd git
require_cmd docker
require_file Dockerfile

echo "All preconditions met."
```

---

### Exercise 7: Retry Wrapper
Write a function that retries any command a given number of times.

```bash
#!/bin/bash
retry() {
    local attempts=$1
    shift                       # the rest is the command to run
    local n=1
    until "$@"; do
        if (( n >= attempts )); then
            echo "Failed after $n attempts: $*" >&2
            return 1
        fi
        echo "Attempt $n failed, retrying..."
        ((n++))
        sleep 1
    done
    echo "Succeeded on attempt $n"
}

retry 3 curl -sf https://example.com
```

---

### Exercise 8: Confirmation Prompt
A reusable yes/no confirmation function.

```bash
#!/bin/bash
confirm() {
    local prompt=${1:-"Are you sure?"}
    read -p "$prompt [y/N]: " answer
    case $answer in
        [yY]|[yY][eE][sS]) return 0 ;;
        *)                 return 1 ;;
    esac
}

if confirm "Delete all temp files?"; then
    echo "Deleting..."
else
    echo "Cancelled."
fi
```

---

### Exercise 9: Format Bytes Human-Readable
Convert a byte count into KB/MB/GB.

```bash
#!/bin/bash
human_size() {
    local bytes=$1
    local units=("B" "KB" "MB" "GB" "TB")
    local i=0
    while (( bytes >= 1024 && i < 4 )); do
        bytes=$(( bytes / 1024 ))
        ((i++))
    done
    echo "${bytes}${units[$i]}"
}

human_size 512          # 512B
human_size 2048         # 2KB
human_size 5242880      # 5MB
```

---

### Exercise 10: Challenge — A Mini Utility Library
Build a sourceable `utils.sh` library with logging, validation, and helpers, then use it from a second script.

<details>
<summary>Click to reveal solution</summary>

**utils.sh** — the library (no shebang execution; meant to be sourced):

```bash
#!/bin/bash
# utils.sh — reusable helper library. Source it: source ./utils.sh

# --- Logging ---
_log()  { echo "[$(date '+%F %T')] $*"; }
info()  { _log "INFO:  $*"; }
warn()  { _log "WARN:  $*" >&2; }
error() { _log "ERROR: $*" >&2; }
die()   { error "$*"; exit 1; }

# --- Validation ---
is_number() { [[ $1 =~ ^-?[0-9]+$ ]]; }
is_set()    { [[ -n ${1:-} ]]; }

require_cmd() {
    command -v "$1" &>/dev/null || die "Missing required command: $1"
}

# --- Helpers ---
confirm() {
    read -p "${1:-Continue?} [y/N]: " a
    [[ $a =~ ^[yY] ]]
}

human_size() {
    local b=$1 u=("B" "KB" "MB" "GB" "TB") i=0
    while (( b >= 1024 && i < 4 )); do b=$((b/1024)); ((i++)); done
    echo "${b}${u[$i]}"
}
```

**deploy.sh** — a consumer of the library:

```bash
#!/bin/bash
# deploy.sh — uses utils.sh

# Source the library relative to this script's location
script_dir=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
source "$script_dir/utils.sh"

info "Starting deployment"

require_cmd git
require_cmd docker

if ! is_set "$1"; then
    die "Usage: $0 <environment>"
fi

env=$1
info "Target environment: $env"

if [[ $env == "prod" ]]; then
    confirm "Deploy to PRODUCTION?" || die "Aborted by user"
fi

info "Deploying to $env..."
info "Done."
```

> **Key idea:** a library is just a file of functions you `source`. The
> `script_dir` trick makes the source path work no matter where you run the
> script from.

</details>

---

## Quick Reference

| Syntax | What It Does |
|--------|-------------|
| `name() { ... }` | Define a function |
| `name arg1 arg2` | Call a function with arguments |
| `$1`, `$2` | Positional arguments inside the function |
| `"$@"` | All arguments (quote it!) |
| `$#` | Argument count |
| `local var=x` | Declare a function-local variable |
| `return N` | Set the function's exit code (0–255) |
| `echo "$result"` | "Return" data to be captured |
| `out=$(func args)` | Capture a function's output |
| `$?` | Exit code of the last call |
| `shift` | Drop `$1`, shifting the rest left |
| `source file` / `. file` | Load functions from another file |

---

## Checklist

- [ ] I can define and call functions
- [ ] I understand `return` sets a status, not a value
- [ ] I "return" data by echoing and capturing with `$(...)`
- [ ] I declare internal variables with `local`
- [ ] I pass and forward arguments with `"$@"`
- [ ] I use `$#` to validate argument count
- [ ] I can write guard-clause helpers like `die` and `require_cmd`
- [ ] I can build a retry wrapper around any command
- [ ] I can source a function library into another script
- [ ] I built a reusable utility library

---

> **Tomorrow (Day 11)**: Arrays & string manipulation — indexed and associative arrays, and slicing/transforming text with parameter expansion.
