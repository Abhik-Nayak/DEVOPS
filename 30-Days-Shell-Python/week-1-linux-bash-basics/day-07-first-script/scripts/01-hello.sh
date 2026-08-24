#!/bin/bash
# =============================================================
# 01-hello.sh -- The simplest possible shell script
# Demonstrates: shebang line, echo command, running a script
# =============================================================

echo "Hello, World!"
echo "This is my first shell script."
echo "It ran successfully!"
echo "Script name:       $0"
echo "First argument:    $1"
echo "Second argument:   $2"
echo "Number of args:    $#"
echo "All args:          $@"
echo "Exit code of last command: $?"
echo "Process ID:        $$"
