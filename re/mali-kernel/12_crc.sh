#!/bin/bash
cd ~/ota-work/vendorlibs/lib/modules
O=<project>/re/mali-kernel
V=~/ota-work/apctv/vmx/vmlinux
python3 - <<'P' > $O/12_versions.txt
import struct,subprocess
d=open('mali_kbase.ko','rb').read()
out=subprocess.run(['arm-linux-gnueabi-readelf','-S','-W','mali_kbase.ko'],capture_output=True,text=True).stdout
for l in out.splitlines():
    if '__versions' in l:
        p=l.split(']')[1].split(); off=int(p[3],16); size=int(p[4],16)
for i in range(0,size,64):
    crc=struct.unpack_from('<I',d,off+i)[0]; name=d[off+i+4:off+i+64].split(b'\0')[0].decode()
    print(f'{crc:08x} {name}')
P
wc -l $O/12_versions.txt
arm-linux-gnueabi-nm $V | grep ' __crc_' | awk '{print $1, substr($3,7)}' > /tmp/vcrc.txt
wc -l /tmp/vcrc.txt
arm-linux-gnueabi-nm $V | grep -E ' __ksymtab_' | sed 's/.*__ksymtab_//' | sort -u > $O/12_vmlinux_exports.txt
wc -l $O/12_vmlinux_exports.txt
# compare
python3 - <<P
v={}
for l in open('/tmp/vcrc.txt'):
    a,b=l.split(); v[b]=a
m=mis=miss=0
for l in open('$O/12_versions.txt'):
    c,n=l.split()
    if n not in v: miss+=1; print('MISSING',n)
    elif v[n]!=c: mis+=1; print('MISMATCH',n,c,v[n])
    else: m+=1
print('match',m,'mismatch',mis,'missing',miss)
P
strings -a $V | grep -m3 'Linux version'
for s in dma_fence_init dma_fence_signal dma_fence_add_callback dma_fence_get_status dma_fence_context_alloc dma_fence_default_wait dma_fence_release sync_file_create sync_file_get_fence dma_buf_get dma_buf_put dma_buf_attach dma_buf_map_attachment dma_buf_export dma_buf_fd dma_buf_kmap dma_buf_vmap dma_buf_mmap of_devfreq_cooling_register_power devfreq_cooling_unregister devfreq_add_device devm_devfreq_add_device devfreq_recommended_opp dev_pm_opp_set_regulators dev_pm_opp_set_prop_name dev_pm_opp_of_add_table iommu_domain_alloc iommu_present thermal_zone_get_temp sunxi_get_soc_bin sunxi_get_module_param_from_sid register_shrinker vmf_insert_pfn_prot vm_insert_pfn_prot get_user_pages_remote pin_user_pages pin_user_pages_remote unpin_user_page dma_resv_lock reservation_object_lock dma_resv_get_excl_rcu reservation_object_get_excl_rcu kthread_create_worker kthread_queue_work dev_pm_opp_get_opp_count devfreq_get_devfreq_by_phandle __arm_smccc_smc arm_smccc_1_1_get_conduit memory_group_manager_get pm_runtime_force_suspend ktime_get_raw_ts64 mmu_notifier_register devm_ioremap_resource regulator_get_optional of_dma_is_coherent dma_buf_begin_cpu_access; do if grep -qx "$s" $O/12_vmlinux_exports.txt; then echo "Y $s"; else echo "N $s"; fi; done
