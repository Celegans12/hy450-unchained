UE=~/ota-work/apctv/ue_july
strings -n 6 $UE | grep -iE 'rsa|padding|signature size|key size|unpadded|4096|2048' | grep -vE '^_Z' | sort -u | head -40
echo "== payload_verifier source strings"
strings -n 6 $UE | grep -iE 'payload_verifier|VerifyRawSignature|PadRSA' | sort -u | head
