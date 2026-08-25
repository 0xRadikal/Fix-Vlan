<div align="center">

# 🔬 Fix-Vlan

### Packet-Level, Bottom-Up Diagnosis of a GPON / PPPoE Fiber Connection Failure

**Huawei HG8310M ONT · PPPoE Error 651 · No PADO for ~8 months · Optical state O5**

[![Layer](https://img.shields.io/badge/approach-bottom--up%20L1→L7-blue)](#3--methodology--trust-nothing-verify-everything)
[![Evidence](https://img.shields.io/badge/evidence-packet%20%2B%20device%20CLI-success)](#5--key-findings)
[![Root Cause](https://img.shields.io/badge/root%20cause-OLT%20provisioning%20gap-critical)](#6--root-cause-verified-not-guessed)
[![Secrets](https://img.shields.io/badge/secrets-masked-informational)](#11--security--privacy)

🌐 **Language:** **English (this document)** · [فارسی](https://github.com/0xRadikal/Fix-Vlan/blob/main/README.fa.md)

</div>

---

> **TL;DR** — After a full **bottom-up, packet-level** investigation (VLAN 1–4094 sweep,
> a fixed-and-proven analyzer, and telnet engineering-CLI diagnostics), the verified
> root cause is that the **OLT registered the ONU (state O5, ONU-ID 43) but never
> provisioned a data-service GEM port / T-CONT / service-VLAN / bridge via OMCI**.
> The upstream `PADI` is therefore dropped **at the PON layer**, so **no `PADO`
> returns on any VLAN**. This is an **ISP / OLT-side provisioning gap** — *not* a
> modem, VLAN, firmware, or optical fault, and **no ONT firmware upgrade can fix it**.

> ⚠️ **Privacy:** every credential, serial number, MAC address, public IP and hostname
> in this repository has been **masked** (`<REDACTED_*>`). See [§11](#11--security--privacy).

> 📄 **ISP hand-off:** a ready-to-send, bilingual (EN + FA) provisioning request for the
> operator is in [`docs/ISP_HANDOFF.md`](https://github.com/0xRadikal/Fix-Vlan/blob/main/docs/ISP_HANDOFF.md).

---

## 📑 Table of Contents

1. [Overview](#1--overview)
2. [Topology](#2--topology)
3. [Methodology — Trust Nothing, Verify Everything](#3--methodology--trust-nothing-verify-everything)
4. [PPPoE / GPON Primer](#4--pppoe--gpon-primer)
5. [Key Findings](#5--key-findings)
6. [Root Cause (Verified, Not Guessed)](#6--root-cause-verified-not-guessed)
7. [What the ISP Must Do](#7--what-the-isp-must-do)
8. [Repository Layout](#8--repository-layout)
9. [Complete Tool Reference (every file, linked)](#9--complete-tool-reference)
10. [Telnet Command Lists](#10--telnet-command-lists)
11. [Security & Privacy](#11--security--privacy)
12. [Status & Remaining Work](#12--status--remaining-work)

---

## 1 · Overview

A residential **GPON fiber** line fails to establish a **PPPoE** session
(**Windows error 651 = "the remote computer did not respond"**) and has done so for
roughly **8 months**, even though the optical layer is perfectly healthy
(**PLOAM state O5**, normal Rx/Tx power).

This repository is the **complete, auditable record** of the investigation:

* the **tooling** built to generate and capture packet-level evidence (PowerShell +
  C# P/Invoke to `wpcap.dll`, driven remotely over a reverse-SSH tunnel — the Windows
  host has **no Python**);
* the **experiments** run (a full VLAN 1–4094 discovery sweep, positive-control
  injection, dial captures, web-UI probing, telnet engineering-CLI diagnostics);
* and the **verified root cause** with the exact evidence that supports it.

Every claim below is backed by a captured frame or a device-CLI readout. **No
guessing.**

---

## 2 · Topology

```text
┌────────┐   ┌──────────────────┐   reverse SSH    ┌────────────────────┐
│ Agent  │──▶│ Ubuntu server     │──127.0.0.1:2222─▶│ Windows 10 host     │
└────────┘   │ <REDACTED_SERVER_IP> │   tunnel        │ <REDACTED_HOSTNAME> │
             └──────────────────┘                    └─────────┬──────────┘
                                                               │ Realtek Ethernet NIC
                                                               ▼
                                              ┌──────────────────────────────┐
                                              │ Hyper-V External vSwitch       │
                                              │  "PPPoE-VLAN827"  (+ MonTrunk) │
                                              └───────────────┬────────────────┘
                                                              ▼
                                              ┌──────────────────────────────┐
                                              │ Huawei HG8310M ONT             │
                                              │ 192.168.100.1 · pure bridge    │
                                              └───────────────┬────────────────┘
                                                              ▼ GPON fiber
                                              ┌──────────────────────────────┐
                                              │ Fiberhome OLT (ISP)            │
                                              └───────────────┬────────────────┘
                                                              ▼
                                                         Internet / BRAS
```

**Injection / sniffing plane:** because the physical NIC is hidden beneath the
Hyper-V vSwitch and invisible to Npcap, a second **trunk-mode** management vNIC —
**`MonTrunk`** — is attached to the same vSwitch as an inject-and-sniff port
(Npcap device `\Device\NPF_{…E684ADD}`). All raw 802.1Q-tagged PPPoE frames are sent
and captured there.

---

## 3 · Methodology — Trust Nothing, Verify Everything

The investigation followed the OSI stack **bottom-up** (L1 → L7) and applied two
independent techniques to make every result *trustworthy* rather than merely *plausible*:

| # | Principle | How it was enforced |
|---|-----------|---------------------|
| 1 | **Positive control** | Before trusting any "0 PADO" result, synthetic `PADO`/`PADS` frames were injected on VLAN 827 to **prove the detector is not blind** (see [`positive_control.ps1`](https://github.com/0xRadikal/Fix-Vlan/blob/main/tools/positive_control.ps1)). |
| 2 | **Cross-layer corroboration** | The L2 sweep result was cross-checked against the ONT's own **GPON engineering-CLI counters** over telnet — two independent sources agreeing. |
| 3 | **Well-formedness proof** | Our own PADIs were verified to be correctly 802.1Q-tagged (`eth.type==0x8100`, `vlan.etype==0x8863`) before concluding "no reply" (see [`deep_frame_probe.ps1`](https://github.com/0xRadikal/Fix-Vlan/blob/main/tools/deep_frame_probe.ps1)). |
| 4 | **Field-name verification** | The tshark filter fields themselves were validated — which uncovered a real analyzer bug (below). |

### 🐞 The analyzer bug that was found and fixed

The original analyzer filtered on `pppoed.code==0x07`, which **always returns 0 in
Wireshark/tshark 4.6.5** because that field does not exist under that name. The
correct field is **`pppoe.code`** (the *protocol* filter is `pppoed`, but the *code*
field is `pppoe.code`; Host-Uniq is `pppoed.tags.host_uniq`).

* A blind analyzer would have **silently missed a real PADO**.
* After the fix, the positive control correctly reported **`PADO=6 / PADS=6`** and
  extracted `vlan.id=827` — proving the analyzer now works.
* The full 4094-VLAN sweep was then **re-analysed** and still showed **0 PADO
  everywhere** — now a *trustworthy* zero.

> This is exactly why the "check your own scanner, maybe it has a bug" instruction
> mattered: the suspicion was **correct**, and the bug was real.

---

## 4 · PPPoE / GPON Primer

<details>
<summary><b>PPPoE Discovery stage (click to expand)</b></summary>

| Frame | Code | EtherType | Direction |
|-------|------|-----------|-----------|
| **PADI** — Initiation | `0x09` | `0x8863` (discovery) | client → broadcast |
| **PADO** — Offer      | `0x07` | `0x8863`             | server → client |
| **PADR** — Request    | `0x19` | `0x8863`             | client → server |
| **PADS** — Session-confirm | `0x65` | `0x8863`        | server → client |
| **PADT** — Terminate  | `0xa7` | `0x8863`             | either |
| *session data*        | —      | `0x8864` (session)   | both |

If the client sends `PADI` and **never receives `PADO`**, Windows reports **error 651**.
The whole investigation is essentially: *"why does our PADI never earn a PADO?"*

</details>

<details>
<summary><b>802.1Q VLAN tagging & GPON PLOAM state machine (click to expand)</b></summary>

* **802.1Q tag** EtherType = `0x8100`; **VLAN 827** = `0x033b`.
* **GPON PLOAM registration:** `O1 → O2 → O3 (ranging / SN) → O4 → O5 (operational)`.
  ONU-ID is assigned during `O3 → O4`.
* After registration the OLT pushes the **data service** (GEM port + T-CONT +
  service-VLAN + bridge mapping) to the ONU via **OMCI**. *This is the step that
  is missing here.*

</details>

---

## 5 · Key Findings

### 5.1 Full VLAN sweep (1–4094)

One 802.1Q-tagged `PADI` was transmitted **per VLAN** (Host-Uniq encodes the VLAN id
so any reply could be attributed to its VLAN). Result:

> ### **0 PADO / 0 PADS across all 4094 VLANs.**

VLAN 827 is therefore **not "the wrong VLAN"** — *no* VLAN answers at all. The fault
lies **below** the PPPoE/VLAN layer.

### 5.2 Telnet engineering-CLI diagnosis (the decisive evidence)

Telnet (port 23) is open; engineer shell reached via `<TELNET_USER>` → `su` → `SU_WAP>`:

| Command | Result | Interpretation |
|---------|--------|----------------|
| `display onu info` | `onuid:43 · reg status:O5` | **ONU is fully registered**; OLT accepted the SN & assigned ONU-ID 43 |
| PLOAM log | `O1→O2→O3→O4→O5` | Ranging + registration succeeded → **SN/PLOAM auth is NOT the problem** |
| `display optic` | Rx ≈ −24.2 dBm / Tx ≈ +2.3 dBm | Optics normal |
| `display pon statistics` (2 snapshots) | **Rx gem +15 000**, **Tx gem frozen**, `Tx octets = 0`, `Tx unicast = 0` | Downstream floods arrive; **no user data ever leaves upstream** |
| `display poncnt gemport upstatistic` | `ERROR 0xfc000105` | **No upstream data GEM port exists** |
| `display wan layer all` | *(empty)* | Pure bridge (expected) |
| `display macaddress` | PC MAC learned on Port 1 / VLAN 1 | LAN → ONT bridge path is healthy |

The single most damning number: **`Tx octets = 0`** — over its entire uptime the ONU
has sent **zero** user bytes upstream (only OMCI management traffic). There is simply
no upstream data path for a `PADI` to travel through.

---

## 6 · Root Cause (Verified, Not Guessed)

> The ONT is **optically synced and GPON-registered** (`O5`, `ONU-ID 43`), but the
> OLT has **NOT provisioned a data-service GEM port + T-CONT + service-VLAN + bridge
> mapping** (normally pushed via **OMCI** after registration) for this ONU.
>
> Consequently the upstream **`PADI` is dropped at the PON layer**, so **no `PADO`
> ever returns — on any VLAN**. This is an **OLT-side (ISP) service-provisioning
> gap**, not a modem-config, VLAN, firmware, or optical fault.

### Why a firmware upgrade cannot fix this

The missing piece (GEM / T-CONT / service-VLAN profile) is **pushed by the OLT via
OMCI**. No ONT firmware version can *synthesise* an upstream data service the OLT has
not provisioned. Firmware may be upgraded for stability, but it **cannot substitute**
for OLT-side service configuration.

---

## 7 · What the ISP Must Do

The ONU **is registered** — `ONU-ID 43`, state `O5`, SN `<REDACTED_SN>`, Rx ≈ −24.2 dBm.
Please **add / repair the DATA service** for this ONU on the OLT:

- a **GEM port** bound to a **T-CONT**,
- carrying the correct **service VLAN**,
- with a **bridge / line-profile** so PPPoE (EtherType `0x8863` / `0x8864`) is carried
  **upstream** to the BRAS.

Currently there is **no upstream data GEM** (`Tx octets = 0`), so the PPPoE `PADI`
never reaches the BRAS and no `PADO` is ever returned.

> 📄 A **ready-to-send, bilingual (English + Persian)** version of this request —
> with the full evidence table — is provided in
> [`docs/ISP_HANDOFF.md`](https://github.com/0xRadikal/Fix-Vlan/blob/main/docs/ISP_HANDOFF.md).

---

## 8 · Repository Layout

```text
Fix-Vlan/
├── README.md                 ← this document (English)
├── README.fa.md              ← Persian translation (نسخهٔ فارسی)
├── .gitignore                ← excludes secrets & packet captures
├── docs/
│   ├── SESSION_LOG.md        ← full, timestamped investigation log + root cause
│   └── ISP_HANDOFF.md        ← bilingual (EN+FA) ISP provisioning hand-off
├── telnet-cmds/              ← read-only telnet command lists (see §10)
│   ├── tcmds_read.txt
│   ├── tcmds_omci.txt
│   ├── tcmds_omci2.txt
│   ├── tcmds_flow.txt
│   └── tcmds_gem.txt
└── tools/                    ← 114 PowerShell + shell tools (see §9)
```

📄 **Full narrative:** [`docs/SESSION_LOG.md`](https://github.com/0xRadikal/Fix-Vlan/blob/main/docs/SESSION_LOG.md)
· **ISP hand-off:** [`docs/ISP_HANDOFF.md`](https://github.com/0xRadikal/Fix-Vlan/blob/main/docs/ISP_HANDOFF.md)
· **Persian README:** [`README.fa.md`](https://github.com/0xRadikal/Fix-Vlan/blob/main/README.fa.md)

---
## 9 · Complete Tool Reference

Every file under [`tools/`](https://github.com/0xRadikal/Fix-Vlan/tree/main/tools) is
listed below, grouped by purpose, with a direct link and a description of **what it
does and why it exists**. The tools were built iteratively during a live
investigation, so some groups contain several evolutionary variants of the same idea
— these are all kept for a complete, auditable record and are marked accordingly.

Legend: ⭐ = primary/decisive tool · 🔁 = evolutionary variant/iteration · 🧪 = one-off experiment

### 9.0 · Star tools (start here)

| Tool | What it does |
|------|--------------|
| ⭐ [`vlan_scanner.ps1`](https://github.com/0xRadikal/Fix-Vlan/blob/main/tools/vlan_scanner.ps1) | **The VLAN scanner.** C# P/Invoke to `wpcap.dll`; sends one 802.1Q-tagged `PADI` **per VLAN** on the `MonTrunk` trunk port, encoding the VLAN id in the Host-Uniq tag (`"VL"+hi+lo`) so replies can be attributed. Params `-Start 1 -End 4094`, 8 ms spacing. This is the engine of the full 1–4094 sweep. |
| ⭐ [`scan_analyze.ps1`](https://github.com/0xRadikal/Fix-Vlan/blob/main/tools/scan_analyze.ps1) | **The analyzer (bug-fixed).** tshark-based; counts `PADO`/`PADS` and extracts VLAN + Host-Uniq. Contains the critical **`pppoed.code` → `pppoe.code`** fix for Wireshark 4.6.5. Usage: `scan_analyze.ps1 -Pcap <capture.pcapng>`. |
| ⭐ [`positive_control.ps1`](https://github.com/0xRadikal/Fix-Vlan/blob/main/tools/positive_control.ps1) | **Proves the analyzer is not blind.** Injects synthetic `PADO (0x07)` + `PADS (0x65)` frames on VLAN 827 (fake server MAC → our MAC) via `wpcap`, then confirms `scan_analyze.ps1` detects them. Validated `PADO=6/PADS=6`. |
| ⭐ [`diag_fields.ps1`](https://github.com/0xRadikal/Fix-Vlan/blob/main/tools/diag_fields.ps1) | **Field-name discovery.** Runs the positive-control pcap through both `pppoed.code` and `pppoe.code` filters to prove which field name is correct in tshark 4.6.5. This is how the analyzer bug was pinned down. |
| ⭐ [`deep_frame_probe.ps1`](https://github.com/0xRadikal/Fix-Vlan/blob/main/tools/deep_frame_probe.ps1) | **Proves our PADIs are well-formed.** Confirms `eth.src==our MAC`, `eth.type==0x8100`, `vlan.etype==0x8863` — i.e. our probes really are correctly VLAN-tagged PPPoE-discovery frames before we conclude "no reply". |
| ⭐ [`telnet_login2.ps1`](https://github.com/0xRadikal/Fix-Vlan/blob/main/tools/telnet_login2.ps1) | **The telnet key.** Raw-TCP telnet client (no `telnet.exe` dependency) with IAC negotiation and a credential-fallback list; on success runs `?` to enumerate the CLI and probes `su` (engineer mode). Read-only. *(Working credentials masked.)* |
| ⭐ [`telnet_run.ps1`](https://github.com/0xRadikal/Fix-Vlan/blob/main/tools/telnet_run.ps1) | **The telnet workhorse.** Generic runner: logs in, enters `su` (`SU_WAP>`), then executes a list of commands from a `-CmdFile` and prints each command + output. Reads credentials from an external file (not hard-coded). Used with the [`telnet-cmds/`](#10--telnet-command-lists) lists. |
| ⭐ [`finalize.ps1`](https://github.com/0xRadikal/Fix-Vlan/blob/main/tools/finalize.ps1) | **Restore-to-stable.** Returns the main vNIC to *untagged* (so the modem web panel + management path stay reachable), keeps `MonTrunk` enabled, and writes a ready-to-run **"go-live"** script to re-tag VLAN 827 and dial the moment the ISP provisions the service. |

### 9.1 · Environment & vSwitch setup

| Tool | What it does |
|------|--------------|
| [`caps.ps1`](https://github.com/0xRadikal/Fix-Vlan/blob/main/tools/caps.ps1) | Reports Windows edition, Hyper-V feature/module state, and NIC driver info — a capability snapshot of the host. |
| [`mkvsw.ps1`](https://github.com/0xRadikal/Fix-Vlan/blob/main/tools/mkvsw.ps1) | Creates the External Hyper-V vSwitch bound to the Realtek NIC (`AllowManagementOS=true`) and resets the driver-level `RegVlanid` to 0. |
| [`vsw.ps1`](https://github.com/0xRadikal/Fix-Vlan/blob/main/tools/vsw.ps1) | Lists existing VM switches, host vNICs, and all net adapters (including hidden/virtual). |
| [`trunkcap.ps1`](https://github.com/0xRadikal/Fix-Vlan/blob/main/tools/trunkcap.ps1) | Adds the second management vNIC **`MonTrunk`** on the same vSwitch in **trunk** mode (`AllowedVlanIdList 1-1000`) so 802.1Q tags are visible to capture. |
| [`cleanmon.ps1`](https://github.com/0xRadikal/Fix-Vlan/blob/main/tools/cleanmon.ps1) | Disables all L3 protocol bindings on `MonTrunk` (but not Npcap) so RAS/PPPoE can't accidentally use it — keeps it a pure sniffer. |
| [`chkmon.ps1`](https://github.com/0xRadikal/Fix-Vlan/blob/main/tools/chkmon.ps1) | Prints the current protocol bindings on `MonTrunk` and `PPPoE-VLAN827`. |
| [`whichnic.ps1`](https://github.com/0xRadikal/Fix-Vlan/blob/main/tools/whichnic.ps1) | Maps every adapter's MAC/ifIndex/status/description — used to identify which vNIC is which. |
| [`iflist.ps1`](https://github.com/0xRadikal/Fix-Vlan/blob/main/tools/iflist.ps1) | Lists dumpcap capture interfaces and maps NetAdapter name → GUID (needed to build the `\Device\NPF_{GUID}` path). |
| [`caplist.ps1`](https://github.com/0xRadikal/Fix-Vlan/blob/main/tools/caplist.ps1) | Prints the dumpcap version and its numbered capture-interface list. |
| [`pychk.ps1`](https://github.com/0xRadikal/Fix-Vlan/blob/main/tools/pychk.ps1) | Checks whether Python / Scapy exist on the host — they don't, which is *why* the C#/wpcap approach was chosen. |
| [`inspect.ps1`](https://github.com/0xRadikal/Fix-Vlan/blob/main/tools/inspect.ps1) | Inspects NIC filter-driver stacking, ESET/firewall processes, Windows Firewall profiles, and RAS/PPPoE phonebook entries. |

### 9.2 · VLAN configuration & verification

| Tool | What it does |
|------|--------------|
| [`setvlan.ps1`](https://github.com/0xRadikal/Fix-Vlan/blob/main/tools/setvlan.ps1) | Reads and sets the driver-level `RegVlanid` (VLAN 827) advanced property on the physical Ethernet adapter. |
| [`vlandef.ps1`](https://github.com/0xRadikal/Fix-Vlan/blob/main/tools/vlandef.ps1) | Shows the current `RegVlanid` value and the IP config on Ethernet. |
| [`vlanverify.ps1`](https://github.com/0xRadikal/Fix-Vlan/blob/main/tools/vlanverify.ps1) | Confirms `RegVlanid` and restarts the adapter to force the VLAN setting to apply. |
| [`vlanproof.ps1`](https://github.com/0xRadikal/Fix-Vlan/blob/main/tools/vlanproof.ps1) | Clears ARP and pings the modem to prove the VLAN vNIC path works. |
| [`vlantest.ps1`](https://github.com/0xRadikal/Fix-Vlan/blob/main/tools/vlantest.ps1) 🧪 | Captures and counts how many frames actually carry a VLAN tag — an early check that tagging is happening. |
| [`untag.ps1`](https://github.com/0xRadikal/Fix-Vlan/blob/main/tools/untag.ps1) | Sets the `PPPoE-VLAN827` vNIC back to **untagged** and re-tests the modem HTTP GET (restore reachability). |
| [`vsweep.ps1`](https://github.com/0xRadikal/Fix-Vlan/blob/main/tools/vsweep.ps1) 🔁 | Parametrised access/trunk VLAN setter (`-Mode access -Vlan 827`) used as a building block by the sweep scripts. |
| [`multisweep.ps1`](https://github.com/0xRadikal/Fix-Vlan/blob/main/tools/multisweep.ps1) 🔁 | Dials across a small explicit VLAN list (e.g. `838,10,11,20,100`) and reports PPPoE results — a pre-cursor to the full scanner. |
| [`quicksweep.ps1`](https://github.com/0xRadikal/Fix-Vlan/blob/main/tools/quicksweep.ps1) 🔁 | Fast two/three-VLAN dial sweep for quick spot-checks. |
| [`bgsweep.ps1`](https://github.com/0xRadikal/Fix-Vlan/blob/main/tools/bgsweep.ps1) 🔁 | Background sweep: sets a VLAN, dials, captures, and analyzes — an automation harness. |
| [`run_827.ps1`](https://github.com/0xRadikal/Fix-Vlan/blob/main/tools/run_827.ps1) 🔁 | Sets the vNIC to VLAN 827, dials, captures on MonTrunk, and reports PPPoE codes. |
| [`run_311.ps1`](https://github.com/0xRadikal/Fix-Vlan/blob/main/tools/run_311.ps1) 🔁 | Same harness targeting VLAN 311 (candidate VLAN test). |
| [`run_312.ps1`](https://github.com/0xRadikal/Fix-Vlan/blob/main/tools/run_312.ps1) 🔁 | Same harness targeting VLAN 312 (candidate VLAN test). |
| [`run_unt.ps1`](https://github.com/0xRadikal/Fix-Vlan/blob/main/tools/run_unt.ps1) 🔁 | Same harness in the **untagged** case (PC untagged, ONT tags). |
| [`run827.ps1`](https://github.com/0xRadikal/Fix-Vlan/blob/main/tools/run827.ps1) 🔁 | Minimal one-liner wrapper that invokes the VLAN-827 run. |

### 9.3 · Dial + capture (PPPoE PADI generation)

These scripts set VLAN 827, start a `dumpcap` capture on `MonTrunk`, then trigger a
PPPoE dial (`rasdial "Broadband Connection"`) so a real `PADI` is emitted and any
reply would be captured. They differ mainly in how aggressively they dial and how
wide the capture window is.

| Tool | What it does |
|------|--------------|
| [`cap_dial.ps1`](https://github.com/0xRadikal/Fix-Vlan/blob/main/tools/cap_dial.ps1) 🔁 | Baseline: start capture → one dial attempt → stop → keep pcap for analysis. |
| [`cap2.ps1`](https://github.com/0xRadikal/Fix-Vlan/blob/main/tools/cap2.ps1) 🔁 | Capture + single dial, filtering the rasdial output for error/success codes. |
| [`cap2way.ps1`](https://github.com/0xRadikal/Fix-Vlan/blob/main/tools/cap2way.ps1) 🔁 | Two-way capture variant that reads creds and reports the dial line + PPPoE frames. |
| [`cap3.ps1`](https://github.com/0xRadikal/Fix-Vlan/blob/main/tools/cap3.ps1) 🔁 | Capture + dial specifically on VLAN 827. |
| [`cap827.ps1`](https://github.com/0xRadikal/Fix-Vlan/blob/main/tools/cap827.ps1) 🔁 | Captures on the **physical Realtek** (below the vSwitch) to see the tag the vSwitch applies. |
| [`captest.ps1`](https://github.com/0xRadikal/Fix-Vlan/blob/main/tools/captest.ps1) 🧪 | Sanity test of `dumpcap` itself, routing stderr to a file to debug capture start-up. |
| [`dial827.ps1`](https://github.com/0xRadikal/Fix-Vlan/blob/main/tools/dial827.ps1) 🔁 | Just dials over the VLAN-827 vSwitch and prints the rasdial status (no capture). |
| [`dbg_dial.ps1`](https://github.com/0xRadikal/Fix-Vlan/blob/main/tools/dbg_dial.ps1) 🔁 | Parametrised (`-Vlan`) debug dial: enables MonTrunk, sets VLAN, captures 16 s, dials, then dumps all PPPoED frames + distinct PADI source MACs. |
| [`mondial.ps1`](https://github.com/0xRadikal/Fix-Vlan/blob/main/tools/mondial.ps1) 🔁 | Finds the MonTrunk NPF device, captures, and dials — monitor-port dial harness. |
| [`megadial.ps1`](https://github.com/0xRadikal/Fix-Vlan/blob/main/tools/megadial.ps1) 🔁 | **Hammer dial**: 45 s capture, dials 6× to guarantee multiple PADI bursts, then summarises `our_PADI / PADO / inbound_real_PPPoED` (filtering out our own + MonTrunk MAC). |
| [`proof_padi.ps1`](https://github.com/0xRadikal/Fix-Vlan/blob/main/tools/proof_padi.ps1) ⭐ | Dials 3× inside a 22 s window and proves our tagged `PADI (0x09, vlan 827)` frames actually appear on the wire, then reports `PADO` count and restores untagged. |
| [`final_probe.ps1`](https://github.com/0xRadikal/Fix-Vlan/blob/main/tools/final_probe.ps1) 🔁 | Late-stage combined set-VLAN → capture → dial → analyze probe. |
| [`passive_listen.ps1`](https://github.com/0xRadikal/Fix-Vlan/blob/main/tools/passive_listen.ps1) 🧪 | Passive listen only: main vNIC untagged, just observe what the network/ONT emits unsolicited. |
| [`physcap_test.ps1`](https://github.com/0xRadikal/Fix-Vlan/blob/main/tools/physcap_test.ps1) 🧪 | Disables MonTrunk so RAS is forced onto the tagged path, then captures — a control for "is MonTrunk interfering?". |
| [`scenarioB.ps1`](https://github.com/0xRadikal/Fix-Vlan/blob/main/tools/scenarioB.ps1) 🧪 | **Scenario B** (PC untagged, ONT tags): dials untagged and compares what the PC sends (`vEthernet-827`) vs what appears on the trunk — tests whether the ONT itself should add the tag. |
| [`scenarioB2.ps1`](https://github.com/0xRadikal/Fix-Vlan/blob/main/tools/scenarioB2.ps1) 🧪 | Scenario B refinement: 22 s capture, dials **twice** to generate multiple PADI bursts, then lists all PPPoE frames + distinct VLAN ids seen. |

### 9.4 · Capture analyzers (tshark)

| Tool | What it does |
|------|--------------|
| [`analyze.ps1`](https://github.com/0xRadikal/Fix-Vlan/blob/main/tools/analyze.ps1) 🔁 | Minimal: total packet count in a pcap. |
| [`analyze2.ps1`](https://github.com/0xRadikal/Fix-Vlan/blob/main/tools/analyze2.ps1) 🔁 | Details PPPoE-Discovery frames and decodes the code byte (`0x09/0x07/0x19/0x65`). |
| [`analyze3.ps1`](https://github.com/0xRadikal/Fix-Vlan/blob/main/tools/analyze3.ps1) 🔁 | Adds a protocol-hierarchy view plus PPPoE VLAN + code listing. |
| [`analyze_ms.ps1`](https://github.com/0xRadikal/Fix-Vlan/blob/main/tools/analyze_ms.ps1) 🔁 | Per-file tallies of tagged PADI, any PADI, PADO, and inbound PPPoED (note: pre-fix field names). |
| [`analyze_sweep.ps1`](https://github.com/0xRadikal/Fix-Vlan/blob/main/tools/analyze_sweep.ps1) 🔁 | Batch analyzer that walks each sweep pcap and dumps raw PPPoED frame data. |
| [`scanner_selfcheck.ps1`](https://github.com/0xRadikal/Fix-Vlan/blob/main/tools/scanner_selfcheck.ps1) 🔁 | Early self-check of the scanner/analyzer chain (superseded by `deep_frame_probe` + `positive_control`). |
| [`b2dump.ps1`](https://github.com/0xRadikal/Fix-Vlan/blob/main/tools/b2dump.ps1) 🧪 | Dumps every frame in a small capture with type/proto/src/dst/vlan. |
| [`diag2.ps1`](https://github.com/0xRadikal/Fix-Vlan/blob/main/tools/diag2.ps1) 🧪 | Lists all frames with eth.type + src/dst + protocol (quick triage). |
| [`montags.ps1`](https://github.com/0xRadikal/Fix-Vlan/blob/main/tools/montags.ps1) 🧪 | Lists all frames by direction/vlan/ethertype and isolates frames **not** sourced from our MAC (i.e. genuinely inbound). |
| [`inspect_inbound.ps1`](https://github.com/0xRadikal/Fix-Vlan/blob/main/tools/inspect_inbound.ps1) 🧪 | Focuses on inbound PPPoED frames (not our MAC) in a capture. |
| [`ipv6_detail.ps1`](https://github.com/0xRadikal/Fix-Vlan/blob/main/tools/ipv6_detail.ps1) 🧪 | Inspects IPv6 source + ICMPv6 types (rules out IPv6 RA noise being mistaken for a reply). |
| [`framedump.ps1`](https://github.com/0xRadikal/Fix-Vlan/blob/main/tools/framedump.ps1) 🧪 | Dumps the modem web-UI `frame.asp` menu items (targets/links) — web-UI mapping helper. |
| [`diag1.ps1`](https://github.com/0xRadikal/Fix-Vlan/blob/main/tools/diag1.ps1) 🧪 | Starts a background capture for ad-hoc diagnosis. |

### 9.5 · Telnet engineering-CLI access

| Tool | What it does |
|------|--------------|
| ⭐ [`telnet_login2.ps1`](https://github.com/0xRadikal/Fix-Vlan/blob/main/tools/telnet_login2.ps1) | Raw-TCP telnet login with IAC negotiation + credential fallback list; enumerates the CLI (`?`) and probes `su`. **Read-only.** |
| ⭐ [`telnet_run.ps1`](https://github.com/0xRadikal/Fix-Vlan/blob/main/tools/telnet_run.ps1) | Generic command runner: login → `su` (`SU_WAP>`) → run commands from a `-CmdFile` → print output. Creds read from an external file. |
| [`telnet_probe.ps1`](https://github.com/0xRadikal/Fix-Vlan/blob/main/tools/telnet_probe.ps1) 🔁 | First telnet probe (raw socket, no `telnet.exe`); logs in and issues only safe read/help commands to learn the CLI. Superseded by `telnet_login2` + `telnet_run`. |

### 9.6 · Modem web-UI probing (read-only HTTP)

All of these authenticate to the HG8310M web UI (`GetRandCount.asp` token → base64
password → `POST /login.cgi`, using the working web-admin account) and then **GET**
status pages. They are **read-only**; the shared login pattern lives in
[`hwlib.ps1`](https://github.com/0xRadikal/Fix-Vlan/blob/main/tools/hwlib.ps1).

| Tool | What it does |
|------|--------------|
| [`hwlib.ps1`](https://github.com/0xRadikal/Fix-Vlan/blob/main/tools/hwlib.ps1) ⭐ | **Shared library**: `HW-Connect` (login, session in `$global:HWS`) + `HW-Get` (authenticated GET). Dot-sourced by the probes below. |
| [`modem_login_test.ps1`](https://github.com/0xRadikal/Fix-Vlan/blob/main/tools/modem_login_test.ps1) | Verifies the web-UI login flow works and reports the result. |
| [`modem_inline.ps1`](https://github.com/0xRadikal/Fix-Vlan/blob/main/tools/modem_inline.ps1) | Self-contained inline login (documents the exact token/base64/cookie/POST sequence). |
| [`modemping.ps1`](https://github.com/0xRadikal/Fix-Vlan/blob/main/tools/modemping.ps1) | Times ICMP ping + raw HTTP GET latency to the modem. |
| [`modemretry.ps1`](https://github.com/0xRadikal/Fix-Vlan/blob/main/tools/modemretry.ps1) | Waits for the web server to recover from locked sessions, then retries TCP 80 + a fresh GET. |
| [`modemstat.ps1`](https://github.com/0xRadikal/Fix-Vlan/blob/main/tools/modemstat.ps1) | Logs in and pulls general modem status pages. |
| [`probe_modem.ps1`](https://github.com/0xRadikal/Fix-Vlan/blob/main/tools/probe_modem.ps1) | Tests which device/optic/eth info pages actually return content (page discovery). |
| [`d2.ps1`](https://github.com/0xRadikal/Fix-Vlan/blob/main/tools/d2.ps1) 🧪 | Scrapes `index.asp` for frames/iframes and all `.asp/.html/.cgi` links (site-map). |
| [`d3.ps1`](https://github.com/0xRadikal/Fix-Vlan/blob/main/tools/d3.ps1) 🧪 | Login + page-fetch iteration variant. |
| [`d4.ps1`](https://github.com/0xRadikal/Fix-Vlan/blob/main/tools/d4.ps1) 🧪 | Login + targeted page-fetch variant. |
| [`discover.ps1`](https://github.com/0xRadikal/Fix-Vlan/blob/main/tools/discover.ps1) 🧪 | Extracts the frame/menu structure from `index.asp`. |
| [`menuscan.ps1`](https://github.com/0xRadikal/Fix-Vlan/blob/main/tools/menuscan.ps1) 🧪 | Enumerates the web-UI menu tree after login. |
| [`framefull.ps1`](https://github.com/0xRadikal/Fix-Vlan/blob/main/tools/framefull.ps1) 🧪 | Lists **all** `.asp` paths referenced anywhere in `frame.asp`. |
| [`wanpages.ps1`](https://github.com/0xRadikal/Fix-Vlan/blob/main/tools/wanpages.ps1) 🧪 | Fetches candidate WAN/PPPoE config pages. |
| [`wancheck.ps1`](https://github.com/0xRadikal/Fix-Vlan/blob/main/tools/wancheck.ps1) 🧪 | Checks the WAN configuration page(s) for existing PPPoE/bridge setup. |
| [`wan_deep_check.ps1`](https://github.com/0xRadikal/Fix-Vlan/blob/main/tools/wan_deep_check.ps1) 🧪 | Deeper WAN-layer inspection via the web UI. |
| [`wan_urls_probe.ps1`](https://github.com/0xRadikal/Fix-Vlan/blob/main/tools/wan_urls_probe.ps1) ⭐ | Probes ~24 standard Huawei WAN/PPPoE/VLAN config-page paths across firmware variants and reports which actually **EXIST** (HTTP 200 + non-trivial length). Confirms this pure-bridge unit exposes no WAN service page. |
| [`read_reset_page.ps1`](https://github.com/0xRadikal/Fix-Vlan/blob/main/tools/read_reset_page.ps1) 🧪 | Reads `reset.asp` to enumerate reboot/restore-default forms & CGI actions (read-only; nothing triggered). |
| [`gpon_auth_probe.ps1`](https://github.com/0xRadikal/Fix-Vlan/blob/main/tools/gpon_auth_probe.ps1) ⭐ | **Read-only** probe for a GPON auth-config page (SN / PLOAM / LOID / equipment-id). Result: no such page in this web UI; `get.cgi` returns a stub. |
| [`modem_config_backup.ps1`](https://github.com/0xRadikal/Fix-Vlan/blob/main/tools/modem_config_backup.ps1) ⭐ | **Full config backup** downloader: logs in and pulls the encrypted `hw_ctree.xml` (tries several backup endpoints), saving a timestamped copy. Read-only — intended to back up *before* any future change. |

### 9.7 · Optical / SN / device-info readers

| Tool | What it does |
|------|--------------|
| [`read_sn_optic.ps1`](https://github.com/0xRadikal/Fix-Vlan/blob/main/tools/read_sn_optic.ps1) ⭐ | Reads device info (SN / model / versions) from `deviceinfo.asp` and optical info (Tx/Rx power, temperature, bias) from `opticinfo.asp`. |
| [`optic.ps1`](https://github.com/0xRadikal/Fix-Vlan/blob/main/tools/optic.ps1) 🔁 | Pulls the optic-info page and prints Tx/Rx power. |
| [`optic2.ps1`](https://github.com/0xRadikal/Fix-Vlan/blob/main/tools/optic2.ps1) 🔁 | Optic reader variant (works around routing to reach the modem directly). |
| [`opticfind.ps1`](https://github.com/0xRadikal/Fix-Vlan/blob/main/tools/opticfind.ps1) 🔁 | Locates the correct optic-info page across firmware layouts. |
| [`optread.ps1`](https://github.com/0xRadikal/Fix-Vlan/blob/main/tools/optread.ps1) 🔁 | Reads and parses optical power values. |
| [`optfinal.ps1`](https://github.com/0xRadikal/Fix-Vlan/blob/main/tools/optfinal.ps1) 🔁 | Final consolidated optic reader. |
| [`fulloptic.ps1`](https://github.com/0xRadikal/Fix-Vlan/blob/main/tools/fulloptic.ps1) 🔁 | Full optical dump plus all `index.asp` hrefs/InitValue pages. |
| [`deepoptic.ps1`](https://github.com/0xRadikal/Fix-Vlan/blob/main/tools/deepoptic.ps1) 🔁 | Robust optic reader with login retries. |
| [`sninfo.ps1`](https://github.com/0xRadikal/Fix-Vlan/blob/main/tools/sninfo.ps1) 🔁 | Extracts SN / serial / equipment-id tokens from device-info pages. |
| [`ponstate.ps1`](https://github.com/0xRadikal/Fix-Vlan/blob/main/tools/ponstate.ps1) ⭐ | Reads PON/registration state indicators from the web UI. |
| [`linkstate.ps1`](https://github.com/0xRadikal/Fix-Vlan/blob/main/tools/linkstate.ps1) 🔁 | Reads optical **LinkStatus / LinkTime** from the web UI. |
| [`dump.ps1`](https://github.com/0xRadikal/Fix-Vlan/blob/main/tools/dump.ps1) 🧪 | Logs in and grabs the optic-info page in one shot (quick dump). |
| [`extract_vals.ps1`](https://github.com/0xRadikal/Fix-Vlan/blob/main/tools/extract_vals.ps1) 🧪 | Extracts interesting JS variable assignments (values) from web pages. |
| [`media_check.ps1`](https://github.com/0xRadikal/Fix-Vlan/blob/main/tools/media_check.ps1) 🧪 | Polls the `PPPoE-VLAN827` vNIC media/connection state over time after setting VLAN 827. |

### 9.8 · Host state, routing & restore

| Tool | What it does |
|------|--------------|
| [`backup.ps1`](https://github.com/0xRadikal/Fix-Vlan/blob/main/tools/backup.ps1) ⭐ | Saves the current network state (adapters, vSwitch, advanced props, `RegVlanid`) so every change is revertible. |
| [`state.ps1`](https://github.com/0xRadikal/Fix-Vlan/blob/main/tools/state.ps1) | Quick state: which iface holds `192.168.100.2`, plus a modem ping. |
| [`state_now.ps1`](https://github.com/0xRadikal/Fix-Vlan/blob/main/tools/state_now.ps1) | Snapshot of vSwitch, ManagementOS vNIC VLAN mode, and all net adapters. |
| [`verify_state.ps1`](https://github.com/0xRadikal/Fix-Vlan/blob/main/tools/verify_state.ps1) ⭐ | Verifies the management path (Wi-Fi/Tailscale up) + vSwitch/vNIC VLAN state — the pre/post-change safety check. |
| [`verify2.ps1`](https://github.com/0xRadikal/Fix-Vlan/blob/main/tools/verify2.ps1) | Confirms SSH/host alive + management adapters up. |
| [`chk.ps1`](https://github.com/0xRadikal/Fix-Vlan/blob/main/tools/chk.ps1) | Confirms tagging works: physical NIC IP gone, VLAN-827 vNIC present, untagged modem unreachable from tagged vNIC. |
| [`routes.ps1`](https://github.com/0xRadikal/Fix-Vlan/blob/main/tools/routes.ps1) | Lists all non-loopback IPv4 interfaces and the route to `192.168.100.1`. |
| [`fixroute.ps1`](https://github.com/0xRadikal/Fix-Vlan/blob/main/tools/fixroute.ps1) | Adds a low-metric on-link route for the modem subnet via the VLAN-827 vNIC. |
| [`xray.ps1`](https://github.com/0xRadikal/Fix-Vlan/blob/main/tools/xray.ps1) | Inspects the `xray_tun` adapter routes/metrics (a co-existing tunnel on the host). |
| [`do_reboot.ps1`](https://github.com/0xRadikal/Fix-Vlan/blob/main/tools/do_reboot.ps1) ⚠️ | Ensures untagged (panel reachable after boot) then reboots the modem via the web UI. *The only state-changing modem action; used deliberately, with the management path preserved.* |
| ⭐ [`finalize.ps1`](https://github.com/0xRadikal/Fix-Vlan/blob/main/tools/finalize.ps1) | Restore-to-stable + writes the "go-live" script (see §9.0). |

### 9.9 · Raw-frame injection primitives (C# / wpcap)

| Tool | What it does |
|------|--------------|
| [`poc_send.ps1`](https://github.com/0xRadikal/Fix-Vlan/blob/main/tools/poc_send.ps1) ⭐ | Proof-of-concept C# P/Invoke to `wpcap.dll` (`pcap_open_live` / `pcap_sendpacket` / `pcap_close`) that sends **one** raw 802.1Q-tagged PADI frame — the injection primitive the scanner is built on. |
| [`poc_verify.ps1`](https://github.com/0xRadikal/Fix-Vlan/blob/main/tools/poc_verify.ps1) ⭐ | Sends a frame **and** verifies it was captured — proves the inject+sniff loop on `MonTrunk` works end-to-end. |

### 9.10 · Shell helpers (run over the reverse-SSH tunnel)

These Bash helpers drive the Windows host from the Ubuntu server. They read
credentials from local `*.env` files **at runtime** (via `awk`) and never hard-code
or print them.

| Tool | What it does |
|------|--------------|
| [`win.sh`](https://github.com/0xRadikal/Fix-Vlan/blob/main/tools/win.sh) ⭐ | Runs a single command on the Windows host over the reverse-SSH tunnel (`sshpass` + port 2222). |
| [`ps.sh`](https://github.com/0xRadikal/Fix-Vlan/blob/main/tools/ps.sh) ⭐ | Executes a PowerShell script from **stdin** on Windows, base64-encoding it (UTF-16LE `-EncodedCommand`) to avoid escaping issues. |
| [`runfile.sh`](https://github.com/0xRadikal/Fix-Vlan/blob/main/tools/runfile.sh) ⭐ | **scp**'s a local `.ps1` to the Windows host and executes it — the reliable path for long scripts (used for the scanner/analyzer). |
| [`putcreds.sh`](https://github.com/0xRadikal/Fix-Vlan/blob/main/tools/putcreds.sh) | Writes the PPPoE credential drop-file on Windows via stdin (never on the command line). |

---

## 10 · Telnet Command Lists

Read-only command lists fed to [`telnet_run.ps1`](https://github.com/0xRadikal/Fix-Vlan/blob/main/tools/telnet_run.ps1)
(`-CmdFile`). They target the HG8310M engineer shell (`SU_WAP>`).

| List | Purpose / key commands |
|------|------------------------|
| [`tcmds_read.txt`](https://github.com/0xRadikal/Fix-Vlan/blob/main/telnet-cmds/tcmds_read.txt) | **Core read-outs**: `display version` / `inner version` / `sysinfo` / `sn` / `optic` / `onu info` / `access mode` / `optmode`, `get rogue status`, `display pppoe_em result`, `omcicmd alarm show`, `display pon statistics`, `display wan layer all`, `display startup info`. |
| [`tcmds_omci.txt`](https://github.com/0xRadikal/Fix-Vlan/blob/main/telnet-cmds/tcmds_omci.txt) | Minimal OMCI MIB dump: `omcicmd mib show`. |
| [`tcmds_omci2.txt`](https://github.com/0xRadikal/Fix-Vlan/blob/main/telnet-cmds/tcmds_omci2.txt) | Deeper OMCI MIB (`mib show 0/256/266/268/281`), `show flow/qos`, `pm show`, `display oam l2shell ethvlan`, `display flow`. |
| [`tcmds_flow.txt`](https://github.com/0xRadikal/Fix-Vlan/blob/main/telnet-cmds/tcmds_flow.txt) | Flow / port / MAC counters: `omcicmd show flow 0`, `display port statistics`, `display macaddress`, `display lanmac/wanmac/productmac`, `display onu info`, `display pon statistics`. |
| [`tcmds_gem.txt`](https://github.com/0xRadikal/Fix-Vlan/blob/main/telnet-cmds/tcmds_gem.txt) | **GEM / T-CONT decisive probes**: `omcicmd show flow/qos all`, `get poncnt upgemport`, `display poncnt gemport upstatistic`, `display poncnt up/dnstatistic`, `display wan layer all`, `display access mode`. *This is where `ERROR 0xfc000105` (no upstream data GEM) came from.* |

---

## 11 · Security & Privacy

This is a **public** repository. Before publishing, **every secret was masked** and
verified absent from the working tree, the commit blobs, and the live remote:

| Secret | Handling |
|--------|----------|
| Web-admin password | → `<REDACTED_WEB_PW>` (30 files) |
| Telnet password(s) | → `<REDACTED_TELNET_PW*>` |
| GPON serial number | → `<REDACTED_SN>` / `<REDACTED_SN_SUFFIX>` |
| Host MAC address | → `<REDACTED_MAC>` |
| Public server IP / hostname | → `<REDACTED_SERVER_IP>` / `<REDACTED_HOSTNAME>` |
| Server-side secret file paths | genericised |

* Shell helpers read credentials from local `*.env` files **at runtime**; nothing is hard-coded.
* [`.gitignore`](https://github.com/0xRadikal/Fix-Vlan/blob/main/.gitignore) excludes
  all `*.env`, credential drop-files (`pc.txt`, `mc*.txt`), tokens, and packet
  captures (`*.pcapng`) so they can never be committed.
* The GitHub token used to push is **never** stored in git config or committed — it is
  supplied only in the push URL at push time.

> These scripts are **diagnostic tools for the owner's own equipment**. The default
> credentials they reference are widely documented vendor defaults; they are masked
> here purely as good hygiene for a public repo.

---

## 12 · Status & Remaining Work

| Aspect | Result |
|--------|--------|
| **VLAN result** | All 4094 VLANs swept → **0 PADO** (verified with a positive control). |
| **PPPoE result** | Still failing — blocked **upstream at the PON layer**. |
| **Internet result** | Not achievable from the customer side alone. |
| **Root cause** | **OLT-side data-service provisioning gap** (no upstream GEM). |
| **Firmware** | Cannot fix this class of fault (service is OLT-pushed via OMCI). |

### Remaining / next steps
- [ ] **ISP action:** provision the data-service GEM/T-CONT/VLAN/bridge for this ONU (see [§7](#7--what-the-isp-must-do) and the hand-off doc [`docs/ISP_HANDOFF.md`](https://github.com/0xRadikal/Fix-Vlan/blob/main/docs/ISP_HANDOFF.md)).
- [ ] **Full config backup** of the modem *before* any future change (tool ready: [`modem_config_backup.ps1`](https://github.com/0xRadikal/Fix-Vlan/blob/main/tools/modem_config_backup.ps1)).
- [ ] **Firmware upgrade** for stability — *with the honest caveat that it will not create the missing upstream service*.
- [ ] **Go-live:** once the ISP provisions the service, run the script emitted by [`finalize.ps1`](https://github.com/0xRadikal/Fix-Vlan/blob/main/tools/finalize.ps1) to re-tag VLAN 827 and dial.

---

<div align="center">

*Built with a bottom-up, evidence-first methodology — no guessing, every claim backed by a captured frame or a device-CLI readout.*

</div>

