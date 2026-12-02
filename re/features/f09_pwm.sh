#!/bin/bash
cd ~/ota-work/julyx/fwjadx
P=$(find . -name PhoneWindowManager.java | head -1); echo $P
S=$(find . -name PrjScreen.java | head -1); echo $S
grep -n -E "tpryauto|tpryxcrt|start_new_keystone|xyz_data|sensor_angle|sensor_offset|hotack_keystone|projective_mode|keystone_limit|ActUdPxCorrect|GsInit|gsensor|SensorManager|motor_ctrl|focus|288|289|switch_bt_speaker|bt_speaker|fan_off_in_bt|cec|CEC|default_source|power_on|poweron|boot_mode|wakeup" $P | head -150
