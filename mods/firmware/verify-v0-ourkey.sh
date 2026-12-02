cd ~/ota-tools/update_engine13/scripts
grep -n 'not in (256, 512)' update_payload/checker.py | head -1
python3 paycheck.py -c --key ~/ota-tools/hy450-ota.pub.pem -t full ~/ota-work/ota-v0/payload.bin 2>&1 | grep -v rsautl | tail -2
echo "our key -> exit ${PIPESTATUS[0]}"
python3 paycheck.py -c --key ~/ota-tools/testkey.pub.pem -t full ~/ota-work/ota-v0/payload.bin 2>&1 | grep -v rsautl | tail -1
echo "testkey -> exit ${PIPESTATUS[0]} (must fail)"
