#!/bin/zsh
# usage: wave.sh <name>  — runs a Gemini wave, retrying on quota exhaustion (up to 6 tries, 25 min apart)
cd "${0:A:h}/.."
for i in 1 2 3 4 5 6; do
  zsh -ic "./logs/run.sh $1 \"\$(cat logs/p_$1.txt)\"" >/dev/null 2>&1
  if grep -q RESOURCE_EXHAUSTED logs/$1.log && [ ! -f logs/$1_notes.md ]; then cp logs/$1.log logs/$1_try$i.log; sleep 1500; else break; fi
done
date; tail -3 logs/$1.log | cut -c1-300; ls -la logs/$1_notes.md
