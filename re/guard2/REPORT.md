# Guard 2.x feature interfaces (offline RE, 2026-12-02)
[C] = decompiled code / disassembly, [I] = inferred. PWM = julyx services PhoneWindowManager.java, MOS = vapps/jadx/MagcubicOS/sources.

## 1. Keystone (4 corners) + profiles
- Call [C] (MOS KeystoneUtils.UpdateKeystone; PWM:7115): ServiceManager.getService("SurfaceFlinger"); Parcel
  writeInterfaceToken("android.ui.ISurfaceComposer") + 8 floats LBx,LBy,LTx,LTy,RTx,RTy,RBx,RBy (inward inset as panel
  fraction = thousandths*0.001); transact(1050, p, null, 0) (one-way).
- Persistence [C]: libsurfaceflinger property_set x8 (0xc6578..0xc6732) writes persist.display.keystone_{lbx..rby} and the SF
  constructor (~0xb2a66) reads them back (*0.001). Scale 1000 [I]. persist.sys.keystone.* / persist.hisi.* are only written by
  the old auto path (persist.sys.keystone_new != 1; ours = 1) -> stale. persist.htc.keystone.* = vendor UI copy only.
- Vendor limits [C]: each >= 0; LTx+RTx, LBx+RBx, LTy+LBy, RTy+RBy <= 1000 (manualKeystoneWidth/Height in /oem/shortcuts.config).
  Reset = all 0 + persist.sys.zoom.value=0,0,0,0,0,0,0,0 + Settings.Global zoom_value=0.
- Auto keystone [C]: only when persist.sys.tpryauto=1 (PWM:979) or broadcasts android.intent.hotack_keystone /
  android.intent.projective_mode; ActUdPxCorrect (PWM:8065) uses persist.sys.zoom.value as manual base. Guard should write the
  same 8 values to persist.sys.zoom.value.

## 2. Lip-sync
- AudioManager.setParameters("spk_delay=N") (MOS TvAudioControl:262); getParameters("spk_delay"). owa_delay=N for SPDIF/ARC,
  reset_audio_delay=1.
- HAL [C] (audio.primary.ares.so ~0xb1ca..0xb244): + get_speaker_delay_offset(source), clamp 0..500, set_speaker_delay ->
  ALSA "DelayLine1..4 Time Set", save_speaker_delay(source) -> ini; restored on HAL open (0xa44c) / reset (0xbd18). Units ms [I];
  per source ([AudioMode] vs [HDMIn AudioMode]) [I]. Only delays speaker audio.

## 3. Picture / PQ (tvserver HIDL vendor.aw.homlet.tvsystem.tvserver@1.0::ITvServer/default)
- Codes [C]: 102 setPQValue(i32 type, i32 value)->i32; 103 getPQValue(i32)->i32; 104 setPictureModeByName(str)->i32;
  105 getPictureModeName()->str; 108 checkPictureMode(i32 8, str)->i32; 109 getPictureModeList()->str vector; 112 getPQConfig.
- Types [C] (MOS PQControl; pq_picturemode.ini): 1 brightness, 2 contrast, 3 saturation, 4 hue, 5 sharpness, 6 backlight
  (0..100); 7 TNR, 8 SNR, 9 DCI, 10 black ext (0..3); 11 gamma (0=1.8,1=2.0,2=2.1,3=2.2,4=2.4); 12 colour temp (0 std,1 cool,
  2 warm); 13 dynamic backlight 0/1. Modes: standard, cinema, vivid, game, energy_saving (+ computer, hdr on HDMI), custom.
- Vendor UI (MOS DisplaySettingsActivity:356/368, 745-789): setPictureMode(name); sliders setBasicControl(1..5). Never call
  factorySetWBValue / setEnv / key setters / factorySetPanel/DDR / factoryImportConfig.
- Java: HwBinder.getService(name,"default"); HwParcel writeInterfaceToken + args; IHwBinder.transact(code, req, rep, 0);
  rep.verifySuccess(); req.releaseTemporaryStorage(); read result.

## 4. HDMI auto-switch
- Sticky broadcast android.intent.action.TIF_HOTPLUG_CHANGE (TvInputHal.java:145), extras device_id (1..3 = HDMI1..3, 4 CVBS),
  state (!=0 plugged). Skip isInitialStickyBroadcast(). Signal: TIF_SIGNAL_CHANGE or wait 2-3 s [I].
- Switch [C] (MOS MainActivity:757): component com.softwinner.awlivetv/.MainActivity, extra input_source "HDMI1"/"HDMI2",
  flags CLEAR_TASK|NEW_TASK. Return: HOME intent on unplug [I]. Debounce ~3 s.
- Poll alternative: ITvServer 30 SubDeviceHDMIGetPortStatus (bit i = port i), 31 current port.

## 5. Sleep timer
- Vendor: PowerManager.shutdown(false, null, false) (launcher PowerActivity:182; PWM:488). Avoid goToSleep (deep standby).
- Guard: AlarmManager.setExactAndAllowWhileIdle(ELAPSED_REALTIME_WAKEUP) -> receiver; prefs deadline; T-60 s warning;
  shutdown via reflection (REBOOT permission, uid 1000). "Lamp off" (dream) as softer option.

## Verify on device
1050 -> persist.display.keystone_* thousandths + survives reboot; spk_delay units/range and saved ini; setPQValue(1,x) ->
custom mode + persistence; TIF_HOTPLUG_CHANGE extras on a real plug.
