p = '<project>/mods/hardening-module/build.sh'
L = open(p).read().split('\n')
i = [n for n, l in enumerate(L) if l.lstrip().startswith('sed -E') and 'hy450:' in l][0]
L[i] = ("  sed -E 's/^([[:space:]]*key[[:space:]]+[0-9]+[[:space:]]+"
        "(PRJ_(FACTORY_RESET|FACTORY_TEST|CLR_DATA|STRESS_TEST|PIC_TEST|TEST_[A-Z_]+)|FACAPI_CVTE_AGING|HISENSE_FAC_[A-Z_]+)"
        "([[:space:]].*)?)$/# hy450: \\1/' $KL/$f.kl > $M/system/vendor/usr/keylayout/$f.kl")
open(p, 'w', newline='\n').write('\n'.join(L))
print(repr(L[i]))
