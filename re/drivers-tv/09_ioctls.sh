#!/bin/bash
cd <project>/re/drivers-tv
python3 09_ioctls.py 'cpu_comm_dev:cpu_comm_ioctl' 'cpu_comm_dev:comm_fd_ioctl' 'mcu_comm_dev:mcu_comm_ioctl' 'hidtvreg_dev:hidtvreg_ioctl' 'ci_dev:ci_ioctl' 'tvutils:tvutils_ioctl' 'sunxi_dtmbip:.*ioctl.*' 'decd:.*ioctl.*' 'ge2d_dev:.*ioctl.*' 'sunxi-ve:.*ioctl.*' 'google-ve:.*ioctl.*' 'dma-buf-test-exporter:.*ioctl.*' 'demux_dev:.*ioctl.*' 'snd_alsa_trid:.*ioctl.*'
