#!/bin/zsh
# usage: run.sh <name> <prompt>
cd "${0:A:h}/.."
S='{"permissions":{"allow":["command(node)","command(ls)","command(cat)","command(grep)","command(head)","command(wc)","command(find)"]}}'
command agy -p "$2" --mode accept-edits --settings "$S" > "logs/$1.log" 2>&1
echo "EXIT $?" >> "logs/$1.log"
