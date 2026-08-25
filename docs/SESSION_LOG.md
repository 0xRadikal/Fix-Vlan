# Fiber PPPoE Troubleshooting — Session Log

Topology: Agent → Ubuntu <REDACTED_SERVER_IP> → reverse SSH 127.0.0.1:2222 → Win10 <REDACTED_HOSTNAME>
→ Realtek Ethernet → Hyper-V External vSwitch → Huawei HG8310M ONT (192.168.100.1, bridge)
→ GPON → Fiberhome OLT → ISP.

Symptom: PPPoE dial fails (Windows error 651 / no PADO) for ~8 months. Optical O5.

## TOOLS BUILT (all in //webapp/work/netfix, run over the reverse SSH tunnel)
- vlan_scanner.ps1  : C# P/Invoke wpcap.dll; sends one 802.1Q-tagged PADI per VLAN on MonTrunk
                      trunk port; Host-Uniq encodes VLAN ("VL"+hi+lo). Capture via dumpcap.
- scan_analyze.ps1  : tshark analyzer. FIXED field bug (see below).
- scanner_selfcheck.ps1, deep_frame_probe.ps1 : validate our PADIs are well-formed.
- positive_control.ps1 : injects synthetic PADO/PADS to PROVE the analyzer can detect a reply.
- diag_fields.ps1   : discovered correct tshark field names.
- telnet_probe.ps1 / telnet_login2.ps1 / telnet_run.ps1 : telnet CLI access to the ONT.
- tcmds_*.txt       : read-only telnet command lists.
- modem_config_backup.ps1 : web config backup (hw_ctree.xml).
- runfile.sh        : scp+exec helper (long scripts).
- gpon_auth_probe.ps1 : read-only web probe of GPON auth pages.

## PART A — FULL VLAN SWEEP (1..4094) result
Sent 4094 tagged PADIs (one per VLAN). Result: 0 PADO, 0 PADS across ALL 4094 VLANs.
=> VLAN 827 is not "wrong"; NO VLAN answers. Problem is below PPPoE.

### CRITICAL: analyzer bug found + fixed (user's suspicion was correct)
- Wireshark 4.6.5: protocol filter is `pppoed` but the CODE field is `pppoe.code` (NOT `pppoed.code`).
- Old analyzer used `pppoed.code==0x07` → always 0 (field doesn't exist) → would MISS a real PADO.
- Positive control: injected 6 synthetic PADO/PADS. Old filter=0 (blind). Fixed filter `pppoe.code`
  → PADO=6 PADS=6, and correctly extracted vlan.id=827 + Host-Uniq 564c033b. Analyzer now TRUSTED.
- Re-analyzed all 6 batches with fixed analyzer: still 0 PADO everywhere (now trustworthy).

## PART B — TELNET ROOT DIAGNOSIS (the decisive part)
Telnet (port 23) OPEN. Login <TELNET_USER>/<REDACTED_TELNET_PW> → WAP> ; `su` → SU_WAP> (engineer mode).

### Device facts
- Firmware main: V3R017C00S100  (inner V300R017C00SPC100B104B104), HW 2B5.A, uboot 2010.03
  (boardinfo also shows SoftVersion V300R015C00SPC150B104)
- GPON SN: <REDACTED_SN> = "HWTC" + "<REDACTED_SN_SUFFIX>" => <REDACTED_SN>
- Optic: LinkStatus ok, Rx -24.20 dBm, Tx +2.30 dBm (normal working range)
- Access mode: gpon. Rogue status: off.

### THE ROOT CAUSE (packet + device level, verified, not guessed)
1. ONU registered fully: PLOAM log O1→O2→O3→O4→O5; `display onu info` => onuid:43 reg status:O5.
   => The OLT DID accept our SN and assigned ONU-ID 43. SN/PLOAM authentication is NOT the problem.
   => Therefore we must NOT change the SN (it is already accepted / the ISP said they'd register it).
2. Upstream user-data is DEAD while downstream floods:
   - `display pon statistics` (two snapshots ~15s apart):
       Rx gem  1355511 → 1370685  (+15k downstream, OLT flooding)
       Tx gem   262 →  262        (ZERO increase — only OMCI management)
       Tx unicast=0, Tx octets=0, Tx packets=0   (NO user data ever sent upstream)
       Rx ploam wrong=0, Rx ploam drop=0 (clean)
   - `display poncnt gemport upstatistic` => ERROR 0xfc000105 (no data GEM port exists)
   - `display poncnt upstatistic` / `dnstatistic` => empty (no per-GEM data flows)
   - `display wan layer all` => empty (pure bridge, expected)
3. LAN side works: `display macaddress` => our PC MAC <REDACTED_MAC> learned on Port 1 / VLAN 1.
   => PC→ONT bridge path is fine; the break is ONT→OLT because there is no upstream data GEM/service.

### CONCLUSION
The ONT is optically synced and GPON-registered (O5, ONU-ID 43), but the OLT has NOT provisioned
a data-service GEM port + VLAN + bridge mapping (via OMCI) for this ONU. Hence upstream PADI is
dropped at the PON layer and no PADO ever returns — on ANY VLAN. This is an OLT-side service
provisioning gap, not a modem config, VLAN, firmware, or optical fault.

### Why a firmware upgrade will NOT fix this
The missing piece (GEM/T-CONT/VLAN service profile) is pushed by the OLT via OMCI after registration.
No ONT firmware version can create an upstream data service the OLT hasn't provisioned. Firmware may
be upgraded for stability, but it cannot substitute for the OLT-side service config.

## WHAT THE ISP MUST DO (give them this)
- ONU is registered: ONU-ID 43, SN <REDACTED_SN>, state O5, Rx -24.2 dBm.
- Please add/repair the DATA service for this ONU on the OLT: a GEM port bound to a T-CONT with the
  correct service VLAN and a bridge/line-profile so PPPoE (EtherType 0x8863/0x8864) is carried
  upstream. Currently there is no upstream data GEM (Tx octets=0), so PPPoE PADI never reaches the BRAS.
