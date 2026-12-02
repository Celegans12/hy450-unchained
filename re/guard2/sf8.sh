#!/bin/bash
D=~/ota-work/sf.dis
grep -n '153284' $D | head
grep -n -E 'b.*<property_set' $D | head
grep -c '@plt' $D
grep -n -E 'blx\s' $D | head -3
