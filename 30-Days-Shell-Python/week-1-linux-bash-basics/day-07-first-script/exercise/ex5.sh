#!/bin/bash
# Simple calculator

if [ $# -ne 3 ]; then
    echo "Usage: $0 <number> <operator> <number>"
    echo "Operators: + - x / %"
    echo "Example: $0 10 + 5"
    exit 1
fi

NUM1=$1
OP=$2
NUM2=$3

case $OP in
    +) RESULT=$(( NUM1 + NUM2 )) ;;
    -) RESULT=$(( NUM1 - NUM2 )) ;;
    x) RESULT=$(( NUM1 * NUM2 )) ;;
    /) 
        if [ "$NUM2" -eq 0 ]; then
            echo "Error: Division by zero"
            exit 1
        fi
        RESULT=$(( NUM1 / NUM2 ))
        ;;
    %) RESULT=$(( NUM1 % NUM2 )) ;;
    *) 
        echo "Unknown operator: $OP"
        exit 1
        ;;
esac

echo "$NUM1 $OP $NUM2 = $RESULT"
