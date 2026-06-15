#1/bin/bash

file=$1

if [[ -z $file ]]; then
    echo "Usage: $0 <filename>"
    exit 1
fi

if [[ ! -e $file ]]; then
    echo "'$file' does not exist"
    exit 1
fi

echo "'$file' exists"

if [[ -f $file ]]; then
    echo "  Type: regular file"
elif [[ -d $file ]]; then
    echo "  Type: directory"
elif [[ -L $file ]]; then
    echo "  Type: symbolic link"
fi

[[ -r $file ]] && echo "  Readable: yes" || echo "  Readable: no"
[[ -w $file ]] && echo "  Writable: yes" || echo "  Writable: no"
[[ -x $file ]] && echo "  Executable: yes" || echo "  Executable: no"
[[ -s $file ]] && echo "  Non-empty: yes" || echo "  Non-empty: no (empty file)"
