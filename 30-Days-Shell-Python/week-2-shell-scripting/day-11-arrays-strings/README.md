# Day 11: Arrays & String Manipulation

## Goal
Learn to store collections of values in arrays (indexed and associative) and to slice, trim, and transform strings using bash parameter expansion — without reaching for `sed`, `awk`, or `cut`.

---

## Core Concepts

### Why Built-In String Handling Matters

Spawning `sed` or `cut` for every small string operation is slow (each one is a separate process) and harder to read. Bash has powerful built-in **parameter expansion** that does substrings, replacement, prefix/suffix stripping, and case conversion — all without an external command.

### Arrays Hold Many Values in One Variable

A plain variable holds one value. An array holds an ordered (or keyed) list. Arrays are essential when you loop over "a list of servers", "the files to process", or "config key/value pairs".

> **Always quote `"${arr[@]}"`.** Unquoted, array expansion word-splits on spaces and breaks on elements that contain them.

---

## Topics to Learn

### 1. Indexed Arrays

```bash
# Create
servers=("web01" "web02" "db01")

# Access
echo "${servers[0]}"        # first element: web01
echo "${servers[-1]}"       # last element:  db01
echo "${servers[@]}"        # all elements
echo "${#servers[@]}"       # number of elements: 3

# Modify
servers[1]="web99"          # replace by index
servers+=("cache01")        # append
unset 'servers[0]'          # remove by index (leaves a gap)

# Iterate
for s in "${servers[@]}"; do
    echo "Server: $s"
done

# Iterate with index
for i in "${!servers[@]}"; do
    echo "$i -> ${servers[$i]}"
done
```

### 2. Associative Arrays (Key/Value)

Must be declared with `declare -A` first.

```bash
declare -A config
config[host]="localhost"
config[port]=5432
config[user]="admin"

echo "${config[host]}:${config[port]}"

# All keys / all values
echo "${!config[@]}"        # host port user
echo "${config[@]}"         # localhost 5432 admin

# Iterate key/value pairs
for key in "${!config[@]}"; do
    echo "$key = ${config[$key]}"
done

# Check if a key exists
if [[ -v config[host] ]]; then
    echo "host is set"
fi
```

### 3. Building Arrays from Output

```bash
# Split a command's output into an array (one element per line)
mapfile -t lines < /etc/hosts          # bash 4+, reads file into array
readarray -t users < <(cut -d: -f1 /etc/passwd)

# From a string with a custom delimiter
IFS=',' read -ra parts <<< "a,b,c,d"
echo "${parts[1]}"          # b
```

> `mapfile`/`readarray` with `-t` strips trailing newlines — the clean way to turn lines into array elements.

### 4. Slicing Arrays

```bash
nums=(10 20 30 40 50)
echo "${nums[@]:1:3}"       # 20 30 40 (3 elements from index 1)
echo "${nums[@]:2}"         # 30 40 50 (from index 2 to end)
```

### 5. String Length and Substrings

```bash
s="deploy-prod-v2.tar.gz"

echo "${#s}"                # length: 21
echo "${s:7}"               # from index 7:  prod-v2.tar.gz
echo "${s:7:4}"             # 4 chars at 7:  prod
echo "${s: -6}"             # last 6 chars:  tar.gz  (note the space!)
```

### 6. Prefix / Suffix Stripping

The single most useful expansion for file paths:

| Expansion | Removes | Example (`s=path/to/file.tar.gz`) |
|-----------|---------|-----------------------------------|
| `${s#*/}` | shortest prefix matching `*/` | `to/file.tar.gz` |
| `${s##*/}` | longest prefix (→ basename) | `file.tar.gz` |
| `${s%.*}` | shortest suffix matching `.*` | `path/to/file.tar` |
| `${s%%.*}` | longest suffix (→ before first dot) | `path/to/file` |

```bash
file="report.2026.csv"
echo "${file%.*}"           # report.2026   (drop extension)
echo "${file##*.}"          # csv           (just the extension)

path="/var/log/app/error.log"
echo "${path##*/}"          # error.log     (basename)
echo "${path%/*}"           # /var/log/app  (dirname)
```

### 7. Search and Replace

```bash
s="path-to-the-file"

echo "${s/-/_}"             # replace FIRST:  path_to-the-file
echo "${s//-/_}"            # replace ALL:    path_to_the_file
echo "${s/#path/PATH}"      # replace at START
echo "${s/%file/FILE}"      # replace at END
echo "${s//-/}"             # delete all dashes: pathtothefile
```

### 8. Case Conversion (bash 4+)

```bash
s="Hello World"
echo "${s^^}"               # HELLO WORLD (all upper)
echo "${s,,}"               # hello world (all lower)
echo "${s^}"                # Hello World (first char upper)
```

### 9. Default and Substitution Values

```bash
echo "${name:-anonymous}"   # use 'anonymous' if name is empty/unset
echo "${name:=anonymous}"   # AND assign it to name
echo "${name:+is set}"      # 'is set' only if name IS set
echo "${name:?must be set}" # error and exit if name is empty/unset
```

---

## Hands-On Exercises

### Exercise 1: Build and Print a Server List

```bash
#!/bin/bash
servers=("web01" "web02" "web03" "db01")

echo "Managing ${#servers[@]} servers:"
for i in "${!servers[@]}"; do
    printf "  %d) %s\n" "$((i + 1))" "${servers[$i]}"
done
```

---

### Exercise 2: Sum an Array of Numbers

```bash
#!/bin/bash
nums=(12 7 33 19 5)
total=0
for n in "${nums[@]}"; do
    ((total += n))
done
echo "Sum of ${#nums[@]} numbers: $total"
```

---

### Exercise 3: Config as an Associative Array

```bash
#!/bin/bash
declare -A settings=(
    [environment]="production"
    [replicas]=3
    [region]="us-east-1"
)

echo "Configuration:"
for key in "${!settings[@]}"; do
    printf "  %-12s = %s\n" "$key" "${settings[$key]}"
done
```

---

### Exercise 4: Split a CSV Line

```bash
#!/bin/bash
line="alice,30,engineer,us-east"
IFS=',' read -ra fields <<< "$line"

echo "Name:     ${fields[0]}"
echo "Age:      ${fields[1]}"
echo "Role:     ${fields[2]}"
echo "Region:   ${fields[3]}"
```

---

### Exercise 5: Extract Filename Parts

```bash
#!/bin/bash
path=${1:-"/var/log/app/backup-2026.tar.gz"}

echo "Full path:  $path"
echo "Directory:  ${path%/*}"
echo "Filename:   ${path##*/}"

name=${path##*/}
echo "Extension:  ${name##*.}"
echo "Base name:  ${name%%.*}"
```

---

### Exercise 6: Sanitize a String for a Filename
Replace spaces and special characters with underscores, lowercase everything.

```bash
#!/bin/bash
raw=${1:-"My Report: Q1 2026 (Final).txt"}

safe=${raw// /_}            # spaces -> underscore
safe=${safe//[^a-zA-Z0-9._-]/}   # drop anything not allowed
safe=${safe,,}              # lowercase

echo "Original:  $raw"
echo "Sanitized: $safe"
```

---

### Exercise 7: Find the Longest String in an Array

```bash
#!/bin/bash
words=("docker" "kubernetes" "git" "terraform" "ci")

longest=""
for w in "${words[@]}"; do
    (( ${#w} > ${#longest} )) && longest=$w
done

echo "Longest: '$longest' (${#longest} chars)"
```

---

### Exercise 8: Reverse an Array

```bash
#!/bin/bash
arr=(1 2 3 4 5)
reversed=()

for (( i = ${#arr[@]} - 1; i >= 0; i-- )); do
    reversed+=("${arr[$i]}")
done

echo "Original: ${arr[*]}"
echo "Reversed: ${reversed[*]}"
```

---

### Exercise 9: Count Word Frequency
Use an associative array as a counter.

```bash
#!/bin/bash
text="apple banana apple cherry banana apple"
declare -A count

for word in $text; do
    ((count[$word]++))
done

for word in "${!count[@]}"; do
    echo "$word: ${count[$word]}"
done
```

---

### Exercise 10: Challenge — Parse and Report on a Server Inventory
Read a file of `name,ip,role,status` lines into arrays and produce a grouped report.

<details>
<summary>Click to reveal solution</summary>

```bash
#!/bin/bash
# inventory-report.sh — parse a CSV inventory and summarize it
# CSV format: name,ip,role,status
# Usage: ./inventory-report.sh servers.csv

file=${1:-"servers.csv"}

if [[ ! -f $file ]]; then
    # Create a sample file if none exists, so the script is runnable
    cat > "$file" <<'EOF'
web01,10.0.1.10,web,up
web02,10.0.1.11,web,down
db01,10.0.2.10,database,up
db02,10.0.2.11,database,up
cache01,10.0.3.10,cache,up
EOF
    echo "Created sample inventory: $file"
    echo ""
fi

declare -A role_count      # role -> number of servers
declare -A status_count    # status -> count
declare -a down_servers    # list of servers that are down

while IFS=',' read -r name ip role status; do
    [[ -z $name ]] && continue        # skip blank lines

    ((role_count[$role]++))
    ((status_count[$status]++))

    if [[ $status == "down" ]]; then
        down_servers+=("$name ($ip)")
    fi
done < "$file"

echo "=== Inventory Report ==="
echo ""

echo "By role:"
for role in "${!role_count[@]}"; do
    printf "  %-12s %d\n" "$role" "${role_count[$role]}"
done

echo ""
echo "By status:"
for status in "${!status_count[@]}"; do
    printf "  %-12s %d\n" "$status" "${status_count[$status]}"
done

echo ""
if (( ${#down_servers[@]} > 0 )); then
    echo "ALERT: ${#down_servers[@]} server(s) down:"
    for s in "${down_servers[@]}"; do
        echo "  - $s"
    done
else
    echo "All servers are up."
fi
```

</details>

---

## Quick Reference

| Syntax | What It Does |
|--------|-------------|
| `arr=(a b c)` | Create an indexed array |
| `"${arr[i]}"` | Element at index `i` |
| `"${arr[@]}"` | All elements (quote it!) |
| `"${#arr[@]}"` | Number of elements |
| `"${!arr[@]}"` | All indices/keys |
| `arr+=(x)` | Append an element |
| `declare -A m` | Declare an associative array |
| `m[key]=val` | Set a key |
| `mapfile -t a < file` | Read file lines into an array |
| `IFS=',' read -ra a <<< "$s"` | Split a string into an array |
| `${#s}` | String length |
| `${s:n:len}` | Substring |
| `${s#pat}` / `${s##pat}` | Strip shortest/longest prefix |
| `${s%pat}` / `${s%%pat}` | Strip shortest/longest suffix |
| `${s/old/new}` / `${s//old/new}` | Replace first / all |
| `${s^^}` / `${s,,}` | Upper / lower case |
| `${var:-default}` | Default if empty |
| `${var:?message}` | Error out if empty |

---

## Checklist

- [ ] I can create, access, and iterate indexed arrays
- [ ] I always quote `"${arr[@]}"`
- [ ] I can use `"${!arr[@]}"` to get indices/keys
- [ ] I can declare and use associative arrays with `declare -A`
- [ ] I can read file lines into an array with `mapfile -t`
- [ ] I can split a string on a delimiter with `IFS=... read -ra`
- [ ] I can get string length and substrings
- [ ] I can strip prefixes/suffixes (basename/dirname/extension)
- [ ] I can search-and-replace within a string
- [ ] I can convert case and use default-value expansions

---

> **Tomorrow (Day 12)**: Process management — `ps`, `kill`, signals, background jobs, and trapping signals for cleanup.
