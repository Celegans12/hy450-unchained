T=~/ota-work/tree/july/vendor/usr/keylayout
grep -lE "FACTORY|CLR_DATA|PRJ_TEST|AGING" $T/*.kl | xargs -n1 basename
echo ---; cat $T/customer_ir_3412.kl
echo ---; grep -hE "FACTORY|CLR_DATA|TEST|AGING" $T/*.kl | sort | uniq -c
