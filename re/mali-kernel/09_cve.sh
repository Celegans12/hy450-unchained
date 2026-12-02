#!/bin/bash
cd ~/ota-work/vendorlibs/lib/modules
O=<project>/re/mali-kernel
M=mali_kbase.ko
arm-linux-gnueabi-objdump -dr $M > /tmp/full.txt
python3 $O/annot.py $M /tmp/full.txt | grep -v mcount | sed -E 's/^ +([0-9a-f]+):\t[0-9a-f]+ \t/\1 /' > $O/09_full_annot.txt
f(){ awk -v s="<$1>:" 'index($0,s){p=1} p&&/^$/{exit} p' $O/09_full_annot.txt > $O/cve_$1.txt; wc -l $O/cve_$1.txt; }
for fn in kbase_mem_flags_change kbase_mem_import kbase_jd_user_buf_pin_pages kbase_vmap_prot kbase_vmap_phy_pages kbase_mem_commit kbase_mem_alias kbase_create_context kbase_context_mmap kbase_mmap kbase_jit_allocate kbase_jit_free kbase_mem_evictable_make kbase_timeline_io_acquire kbasep_timeline_io_read kbase_file_create_kctx kbase_vunmap; do f $fn; done
