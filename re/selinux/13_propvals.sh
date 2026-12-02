#!/bin/bash
T=~/ota-work/tree/july
grep -H -E "finish_burn|updatecustompq|a2dp.sink|wfdsink" $T/vendor/build.prop $T/vendor/default.prop $T/system/system/etc/prop.default $T/system/system/build.prop
