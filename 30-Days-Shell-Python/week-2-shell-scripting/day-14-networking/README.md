# Day 14: Networking Commands

## Goal
Learn the command-line tools to test connectivity, make HTTP requests, resolve DNS, and inspect ports — then combine them into a health-check script. These are the everyday tools for debugging "is it up? can I reach it? why is it slow?"

---

## Core Concepts

### The Layers You'll Touch

When you debug a network problem, you work down a stack of questions:

1. **Is the host reachable at all?** → `ping`
2. **Does the name resolve to an IP?** → `dig`, `nslookup`
3. **Is the right port open?** → `ss`, `nc`
4. **Does the application respond?** → `curl`, `wget`
5. **Where does the path break?** → `traceroute`, `mtr`

Working top-to-bottom isolates *where* a failure is.

### `curl` vs `wget`

| Tool | Best at |
|------|---------|
| `curl` | API calls, inspecting responses/headers, scripting (talks many protocols) |
| `wget` | Downloading files, mirroring, recursive fetches, resilient retries |

For DevOps scripting and health checks, **`curl` is the workhorse**.

---

## Topics to Learn

### 1. Connectivity: `ping` and `traceroute`

```bash
ping google.com               # send packets until Ctrl-C
ping -c 4 google.com          # send exactly 4 packets
ping -c 1 -W 2 8.8.8.8        # 1 packet, 2-second timeout — ideal for scripts
ping -i 0.2 -c 10 host        # 0.2s between packets

traceroute google.com         # show each hop along the route
traceroute -n google.com      # skip DNS lookups (faster, IPs only)
mtr google.com                # live, continuously-updating traceroute (if installed)
```

> In scripts, always bound `ping` with `-c` (count) and `-W` (timeout) so it can't hang forever.

### 2. HTTP with `curl`

```bash
curl https://api.example.com               # print the response body
curl -s https://api.example.com            # silent: no progress meter
curl -sS https://api.example.com           # silent but still show errors
curl -L https://example.com                # follow redirects
curl -I https://example.com                # HEAD request — headers only
curl -i https://example.com                # body PLUS response headers

# Save to a file
curl -o page.html https://example.com
curl -O https://example.com/file.zip       # keep the remote filename

# Send data
curl -X POST -d 'name=abhik&role=devops' https://httpbin.org/post
curl -X POST -H "Content-Type: application/json" \
     -d '{"key":"value"}' https://httpbin.org/post

# Auth & headers
curl -H "Authorization: Bearer $TOKEN" https://api.example.com
curl -u user:pass https://api.example.com

# Timeouts (essential in scripts)
curl --connect-timeout 5 --max-time 10 https://example.com
```

### 3. The Magic of `-w` (Write-Out)

`curl -w` prints metadata after a request — perfect for health checks and timing.

```bash
# Just the HTTP status code
curl -s -o /dev/null -w "%{http_code}" https://example.com

# Timing breakdown
curl -s -o /dev/null -w "DNS: %{time_namelookup}s  Connect: %{time_connect}s  Total: %{time_total}s\n" https://example.com

# Several values at once
curl -s -o /dev/null -w "Code:%{http_code} Size:%{size_download}b Time:%{time_total}s\n" https://example.com
```

> `-o /dev/null` throws away the body; `-w` prints only what you ask for. This combo is the backbone of every curl-based monitor.

### 4. Downloading with `wget`

```bash
wget https://example.com/file.zip          # download
wget -q https://example.com/file.zip        # quiet
wget -O out.zip https://example.com/file    # rename output
wget -c https://example.com/big.iso         # resume a partial download
wget --tries=3 --timeout=10 https://...     # retry on failure
wget -r -np https://example.com/docs/        # recursive, stay in this dir
```

### 5. DNS Resolution

```bash
dig example.com               # full DNS answer section
dig +short example.com        # just the IP(s) — script-friendly
dig example.com MX            # mail records
dig example.com NS            # name servers
dig +short -x 8.8.8.8         # reverse lookup (IP -> name)

nslookup example.com          # simpler, interactive-ish lookup
host example.com              # quick one-liner resolve
getent hosts example.com      # resolve via the system's resolver (respects /etc/hosts)
```

### 6. Ports and Sockets

```bash
ss -tuln                  # listening TCP+UDP ports, numeric (modern)
ss -tulnp                 # also show the owning process (needs root)
ss -tn state established  # active established TCP connections
netstat -tuln             # older equivalent of ss

# Test a single port without a full client
nc -zv example.com 443    # is port 443 open? (-z scan, -v verbose)
nc -zv -w 3 host 22       # with a 3-second timeout

# Bash's built-in TCP test (no nc needed)
timeout 3 bash -c '</dev/tcp/example.com/443' && echo "open" || echo "closed"
```

### 7. Network Interfaces & Routing

```bash
ip addr                   # show interfaces and their IPs (modern)
ip -br addr               # brief, one line per interface
ip route                  # routing table
ip route get 8.8.8.8      # which interface/route reaches a target
hostname -I               # this host's IP address(es)
ifconfig                  # legacy interface listing
```

### 8. Putting It Together: a Health Check

```bash
check_url() {
    local url=$1
    local code
    code=$(curl -s -o /dev/null -w "%{http_code}" --max-time 5 "$url")
    if [[ $code == 200 ]]; then
        echo "[OK]   $url ($code)"
        return 0
    else
        echo "[FAIL] $url ($code)"
        return 1
    fi
}

check_url "https://example.com"
```

---

## Hands-On Exercises

### Exercise 1: Is the Internet Up?

```bash
#!/bin/bash
if ping -c 1 -W 2 8.8.8.8 &>/dev/null; then
    echo "Network: reachable"
else
    echo "Network: DOWN"
    exit 1
fi
```

---

### Exercise 2: Resolve a Hostname to an IP

```bash
#!/bin/bash
host=${1:?Usage: $0 <hostname>}

ip=$(dig +short "$host" | head -1)
if [[ -n $ip ]]; then
    echo "$host resolves to $ip"
else
    echo "Could not resolve $host"
    exit 1
fi
```

---

### Exercise 3: Get an HTTP Status Code

```bash
#!/bin/bash
url=${1:?Usage: $0 <url>}

code=$(curl -s -o /dev/null -w "%{http_code}" --max-time 10 "$url")
echo "$url -> HTTP $code"

case $code in
    2??) echo "Success" ;;
    3??) echo "Redirect" ;;
    4??) echo "Client error" ;;
    5??) echo "Server error" ;;
    000) echo "No response (timeout/DNS/connection failure)" ;;
    *)   echo "Unexpected" ;;
esac
```

---

### Exercise 4: Check If a Port Is Open

```bash
#!/bin/bash
host=${1:?Usage: $0 <host> <port>}
port=${2:?Usage: $0 <host> <port>}

if timeout 3 bash -c "</dev/tcp/$host/$port" 2>/dev/null; then
    echo "$host:$port is OPEN"
else
    echo "$host:$port is CLOSED or unreachable"
    exit 1
fi
```

---

### Exercise 5: Measure Response Time

```bash
#!/bin/bash
url=${1:-https://example.com}

curl -s -o /dev/null -w \
    "DNS lookup:   %{time_namelookup}s\nTCP connect:  %{time_connect}s\nTTFB:         %{time_starttransfer}s\nTotal:        %{time_total}s\n" \
    --max-time 10 "$url"
```

---

### Exercise 6: Download with Retry

```bash
#!/bin/bash
url=${1:?Usage: $0 <url> [output]}
out=${2:-$(basename "$url")}

if wget -q --tries=3 --timeout=15 -O "$out" "$url"; then
    echo "Downloaded $url -> $out ($(du -h "$out" | cut -f1))"
else
    echo "Download failed after 3 tries: $url"
    rm -f "$out"
    exit 1
fi
```

---

### Exercise 7: List Listening Ports

```bash
#!/bin/bash
echo "Listening TCP/UDP ports:"
ss -tuln | tail -n +2 | awk '{ printf "  %-6s %s\n", $1, $5 }' | sort -u
```

---

### Exercise 8: Wait for a Service to Come Up
Poll a port until it accepts connections (handy in startup scripts).

```bash
#!/bin/bash
host=${1:-localhost}
port=${2:-8080}
timeout=${3:-30}

echo "Waiting for $host:$port (up to ${timeout}s)..."
elapsed=0
until timeout 2 bash -c "</dev/tcp/$host/$port" 2>/dev/null; do
    if (( elapsed >= timeout )); then
        echo "TIMEOUT: $host:$port did not come up"
        exit 1
    fi
    sleep 2
    ((elapsed += 2))
done
echo "$host:$port is ready (after ${elapsed}s)"
```

---

### Exercise 9: Query a JSON API

```bash
#!/bin/bash
# Fetch and display public IP info (uses a free API)
response=$(curl -s --max-time 10 "https://httpbin.org/ip")

if [[ -z $response ]]; then
    echo "No response from API"
    exit 1
fi

echo "Raw response:"
echo "$response"

# If jq is installed, parse it nicely
if command -v jq &>/dev/null; then
    echo ""
    echo "Your IP: $(echo "$response" | jq -r '.origin')"
fi
```

---

### Exercise 10: Challenge — Multi-Endpoint Health Monitor
Build a monitor that checks a list of URLs, reports status and response time for each, and exits non-zero if any are down.

<details>
<summary>Click to reveal solution</summary>

```bash
#!/bin/bash
# health-monitor.sh — check multiple endpoints, summarize, alert on failures
# Usage: ./health-monitor.sh [urls-file]
#   urls-file: one URL per line (defaults to a built-in list)

urls_file=${1:-""}

# Load URLs from a file, or use defaults
if [[ -n $urls_file && -f $urls_file ]]; then
    mapfile -t urls < "$urls_file"
else
    urls=(
        "https://google.com"
        "https://github.com"
        "https://example.com"
        "https://this-domain-should-not-exist.invalid"
    )
fi

timeout=5
total=0
ok=0
failed=0

echo "=========================================="
echo "  Health Check — $(date '+%F %T')"
echo "=========================================="
printf "%-45s %-6s %-8s %s\n" "URL" "CODE" "TIME" "STATUS"
echo "------------------------------------------------------------------"

for url in "${urls[@]}"; do
    [[ -z $url ]] && continue          # skip blank lines
    ((total++))

    # Single curl call captures both status code and total time
    result=$(curl -s -o /dev/null \
                  -w "%{http_code} %{time_total}" \
                  --max-time "$timeout" "$url" 2>/dev/null)
    code=${result%% *}
    time=${result##* }

    if [[ $code == 2* || $code == 3* ]]; then
        status="UP"
        ((ok++))
    else
        status="DOWN"
        ((failed++))
        [[ $code == 000 ]] && code="ERR"
    fi

    printf "%-45s %-6s %-8s %s\n" "$url" "$code" "${time}s" "$status"
done

echo "------------------------------------------------------------------"
echo "Total: $total | Up: $ok | Down: $failed"
echo ""

if (( failed > 0 )); then
    echo "ALERT: $failed endpoint(s) are DOWN"
    exit 1
else
    echo "All endpoints healthy."
    exit 0
fi
```

> **Scheduling it:** pair this with Day 13 to run every 5 minutes:
> ```cron
> */5 * * * * /opt/scripts/health-monitor.sh /opt/config/urls.txt >> /var/log/health.log 2>&1
> ```

</details>

---

## Quick Reference

| Command | What It Does |
|---------|-------------|
| `ping -c 4 host` | Send 4 packets |
| `ping -c 1 -W 2 host` | One packet, 2s timeout (scripts) |
| `traceroute host` | Show the route to a host |
| `curl -s url` | Fetch a URL silently |
| `curl -I url` | Headers only (HEAD) |
| `curl -L url` | Follow redirects |
| `curl -o file url` | Save response to a file |
| `curl -X POST -d data url` | POST data |
| `curl -H "Header: v" url` | Add a request header |
| `curl -s -o /dev/null -w "%{http_code}" url` | Get the HTTP status code |
| `curl --max-time 10 url` | Bound total request time |
| `wget -c url` | Download, resuming if partial |
| `dig +short host` | Resolve to IP (script-friendly) |
| `nslookup host` | Resolve a hostname |
| `ss -tuln` | List listening ports |
| `nc -zv host port` | Test if a port is open |
| `</dev/tcp/host/port` | Bash built-in port test |
| `ip addr` / `ip -br addr` | Show interface IPs |
| `hostname -I` | This host's IP(s) |

---

## Checklist

- [ ] I can test reachability with `ping` (bounded by `-c` and `-W`)
- [ ] I can trace a route with `traceroute`
- [ ] I can fetch URLs and inspect headers with `curl`
- [ ] I can get just the HTTP status code with `curl -w "%{http_code}"`
- [ ] I can POST data and set headers/auth with `curl`
- [ ] I set `--max-time`/`--connect-timeout` in scripts
- [ ] I can download files (with resume) using `wget`
- [ ] I can resolve DNS with `dig +short` and `nslookup`
- [ ] I can list listening ports with `ss` and test one with `nc` or `/dev/tcp`
- [ ] I built a multi-endpoint health monitor

---

> **Week 2 complete!** You can now write real automation: conditionals, loops, functions, arrays, process control, scheduling, and network checks.
>
> **Next — Week 3 (Days 15–21): Python Fundamentals** — setup, control flow, data structures, functions, file handling, and error handling.
