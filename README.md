# Fix-Vlan — GPON / PPPoE Fiber Connection Diagnosis

Packet-level, bottom-up diagnosis of a **Huawei HG8310M** GPON ONT that has failed
to establish a **PPPoE** session (Windows **error 651 / no PADO**) for ~8 months,
despite the optical link being fully synchronised (**PLOAM state O5**).

This repository documents the **complete evidence-driven investigation**, the
**tooling built** to gather packet-level proof, and the **verified root cause**.

> ⚠️ **All device-identifying values and credentials in this repository have been
> masked** (`<REDACTED_*>` placeholders). No working passwords, serial numbers,
> MAC addresses, tokens, public IPs or hostnames are published.

---

## 1. Topology

```
Agent
  └─ Ubuntu server (<REDACTED_SERVER_IP>)
       └─ Reverse SSH tunnel  127.0.0.1:2222
            └─ Windows 10 host (<REDACTED_HOSTNAME>)
                 └─ Realtek Ethernet NIC
                      └─ Hyper-V External vSwitch  "PPPoE-VLAN827"
                           └─ Huawei HG8310M ONT (192.168.100.1, pure bridge)
                                └─ GPON fiber
                                     └─ Fiberhome OLT (ISP)
                                          └─ Internet / BRAS
```

The Windows host has **no Python**; all injection/sniffing tooling is written in
**PowerShell + C# P/Invoke to `wpcap.dll`** (Npcap), driven remotely over the
reverse SSH tunnel.

---

## 2. Symptom

* PPPoE dial on VLAN 827 fails with **Windows error 651** (PPPoE server did not respond).
* No **PADO** is ever received in response to our **PADI** broadcasts.
* Optical / GPON layer is healthy: **O5**, Rx ≈ −24.2 dBm, Tx ≈ +2.3 dBm.

---

## 3. Method — bottom-up, packet-level, no guessing

Every claim in this repo is backed by a captured frame or a device-CLI readout.
Two independent verification techniques were used to make the evidence trustworthy:

1. **Positive-control injection** — synthetic `PADO`/`PADS` frames are injected on
   VLAN 827 to *prove the analyzer is not blind* before trusting a "0 PADO" result.
2. **Cross-checking** the Layer-2 sweep result against the ONT's own **GPON
   engineering CLI** counters (telnet).

---

## 4. Key findings

### 4.1 Full VLAN sweep (1–4094)

One 802.1Q-tagged `PADI` was sent per VLAN (Host-Uniq encodes the VLAN id so
replies can be attributed). Result:

> **0 PADO / 0 PADS across ALL 4094 VLANs.**

VLAN 827 is therefore **not "the wrong VLAN"** — *no* VLAN answers. The break is
**below** the PPPoE layer.

### 4.2 Analyzer bug found & fixed (Wireshark/tshark 4.6.5)

The original analyzer used the filter `pppoed.code==0x07`, which **always returns 0
in tshark 4.6.5** because the field does not exist under that name. The correct
field is **`pppoe.code`** (the protocol filter is `pppoed`, but the *code* field is
`pppoe.code`; Host-Uniq is `pppoed.tags.host_uniq`).

* A blind analyzer would have **missed a real PADO**.
* After the fix, the positive control correctly reported **PADO=6 / PADS=6** and
  extracted `vlan.id=827` — proving the analyzer now works. The 4094-VLAN sweep was
  then re-analysed and still showed **0 PADO everywhere** (now *trustworthy*).

### 4.3 Telnet engineering diagnosis (the decisive evidence)

Access via the ONT telnet engineer shell (`<TELNET_USER>` → `su` → `SU_WAP>`):

| Check | Result | Meaning |
|-------|--------|---------|
| `display onu info` | `onuid:43  reg status:O5` | ONU **is** registered; OLT accepted the SN and assigned ONU-ID 43 |
| PLOAM log | O1→O2→O3→O4→O5 | Full ranging + registration succeeded → **SN/PLOAM auth is NOT the problem** |
| `display optic` | Rx −24.2 dBm / Tx +2.3 dBm | Optics normal |
| `display pon statistics` (2 snapshots) | **Rx gem +15k**, **Tx gem frozen**, `Tx octets = 0`, `Tx unicast = 0` | Downstream floods arrive; **no user data ever goes upstream** |
| `display poncnt gemport upstatistic` | `ERROR 0xfc000105` | **No upstream data GEM port exists** |
| `display wan layer all` | empty | Pure bridge (expected) |
| `display macaddress` | PC MAC learned on Port 1 / VLAN 1 | LAN→ONT bridge path is fine |

---

## 5. Root cause (verified, not guessed)

> The ONT is **optically synced and GPON-registered** (O5, ONU-ID 43), but the OLT
> has **NOT provisioned a data-service GEM port + T-CONT + service VLAN + bridge
> mapping** (pushed via OMCI after registration) for this ONU.
>
> Consequently the upstream **PADI is dropped at the PON layer**, so **no PADO ever
> returns — on any VLAN**. This is an **OLT-side (ISP) service-provisioning gap** —
> **not** a modem config, VLAN, firmware, or optical fault.

### Why a firmware upgrade cannot fix this
The missing piece (GEM / T-CONT / service-VLAN profile) is **pushed by the OLT via
OMCI**. No ONT firmware version can synthesise an upstream data service the OLT has
not provisioned. Firmware may be upgraded for stability, but it **cannot substitute**
for OLT-side service configuration.

---

## 6. What the ISP must do

The ONU is registered — **ONU-ID 43, state O5, SN `<REDACTED_SN>`, Rx ≈ −24.2 dBm**.
Please **add / repair the DATA service** for this ONU on the OLT:

* a **GEM port** bound to a **T-CONT**,
* with the correct **service VLAN**,
* and a **bridge / line-profile** so PPPoE (EtherType `0x8863` / `0x8864`) is carried
  **upstream**.

Currently there is **no upstream data GEM** (`Tx octets = 0`), so the PPPoE PADI
never reaches the BRAS.

---

## 7. Repository layout

```
.
├── README.md
├── .gitignore
├── docs/
│   └── SESSION_LOG.md          # full, timestamped investigation log + root cause
├── telnet-cmds/                # read-only telnet command lists (tcmds_*.txt)
└── tools/                      # PowerShell + shell tooling (see below)
```

### Notable tools (`tools/`)

| Tool | Purpose |
|------|---------|
| `vlan_scanner.ps1` | C# P/Invoke `wpcap.dll`; sends one 802.1Q-tagged PADI per VLAN on the trunk port |
| `scan_analyze.ps1` | tshark analyzer (**contains the `pppoe.code` field-bug fix**) |
| `positive_control.ps1` | Injects synthetic PADO/PADS to **prove the analyzer is not blind** |
| `diag_fields.ps1` | Discovered the correct tshark field names |
| `deep_frame_probe.ps1` / `scanner_selfcheck.ps1` | Validate our PADIs are well-formed |
| `telnet_probe.ps1` / `telnet_login2.ps1` / `telnet_run.ps1` | ONT engineer-CLI access & command runners |
| `modem_config_backup.ps1` | Web config backup (`hw_ctree.xml`) |
| `gpon_auth_probe.ps1` | Read-only web probe of GPON auth pages |
| `finalize.ps1` | Restores a stable state and writes a ready-to-run "go-live" script |
| `runfile.sh` / `win.sh` / `ps.sh` / `putcreds.sh` | scp+exec helpers over the reverse SSH tunnel |

---

## 8. Security / privacy note

This is a **public** repository. Before publishing, every secret was **masked**:

* Web-admin password, telnet passwords → `<REDACTED_*_PW>`
* GPON serial number → `<REDACTED_SN>`
* Host MAC address → `<REDACTED_MAC>`
* Public server IP / hostname → `<REDACTED_SERVER_IP>` / `<REDACTED_HOSTNAME>`
* Server-side secret file paths genericised; real `*.env`, credential drop-files
  and `*.pcapng` captures are **git-ignored** and never committed.

The shell helpers read credentials from local `*.env` files **at runtime**
(via `awk`); no credential is hard-coded.

---

## 9. Status

* **VLAN result:** all 4094 VLANs swept → 0 PADO (verified with a positive control).
* **PPPoE result:** still failing — blocked upstream at the PON layer.
* **Internet result:** not achievable from the customer side alone.
* **Remaining action:** OLT-side data-service provisioning by the ISP (see §6).
