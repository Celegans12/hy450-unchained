#!/bin/bash
# usage: g.sh <dir> <regex> [maxlines]
cd "$1" && grep -rnE --include=*.java "$2" . | cut -c1-300 | head -${3:-60}
