#!/usr/bin/env python3
# Compact view of gdb-dumped tables: print only "interesting" fields (names, regs, shifts, callbacks, values).
# usage: 51_aud_tbl.py <data.txt> <start-line-tag> [end-line-tag]
import sys, re
t = open(sys.argv[1]).read().split('\n')
start, end = sys.argv[2], (sys.argv[3] if len(sys.argv) > 3 else None)
on = False
keep = re.compile(r'^\s*(\[\d+\] = \{|name|sname|reg |reg = |shift|mask|invert|on_val|off_val|event|event_flags|id = |iface|access|info|get|put|private_value|tlv|kcontrol_news|num_kcontrols|sink|control|source|connected|stream_name|ops|probe|remove|suspend|resume|read|write|controls|num_controls|dapm|max_register|reg_bits|val_bits|reg_stride|cache_type|startup|shutdown|hw_params|set_sysclk|set_clkdiv|set_fmt|trigger|prepare|channels|rates|formats|playback|capture|mode|attr|attrs|compatible|shutdown|\.)')
for l in t:
    if l.startswith('// ----'):
        if end and end in l: break
        if start in l: on = True
    if on and (l.startswith('//') or keep.search(l)) and '= 0x0,' not in l and not re.search(r'= 0,$|= 0 .\\000.,$|= false,$', l):
        print(l.rstrip())
