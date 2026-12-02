#!/bin/bash
cd <project>/re/drivers-tv
python3 10_switch.py cpu_comm_dev:cpu_comm_ioctl cpu_comm_dev:comm_fd_ioctl mcu_comm_dev:mcu_comm_ioctl ci_dev:ci_ioctl tvutils:tvutils_ioctl sunxi_dtmbip:dtmbip_ioctl decd:dec_ioctl ge2d_dev:svp_ioctl dma-buf-test-exporter:dma_buf_te_ioctl snd_alsa_trid:trid_audio_unlocked_ioctl
