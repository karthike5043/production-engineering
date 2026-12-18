# Production Engineering Portfolio

A standalone portfolio of small, practical projects for Windows Server operations, hardware health, storage, reliability, and safe automation. Each project is designed to be understandable, reviewable, and suitable for learning on a lab system.

## Project roadmap

| # | Project | What it demonstrates | Status |
|---|---|---|---|
| 1 | [Windows Server inventory and approved patching](01_windows_server_inventory/README.md) | PowerShell inventory of OS, hardware, firmware, services, and installed software; careful Windows and application update workflows | Starter built |
| 2 | [Supermicro health with SuperDoctor 5](02_supermicro_health/README.md) | Read server health signals and summarize temperature, fans, power supplies, and service status | Brief ready |
| 3 | [MegaRAID health on Windows](03_megaraid_windows_health/README.md) | Report controller, virtual-drive, physical-drive, cache, and event health without changing RAID configuration | Brief ready |
| 4 | Service-level objective and error-budget calculator | Turn availability measurements into an SLO view and remaining error budget | Planned |
| 5 | Synthetic HTTP/API monitor | Run lightweight checks and report latency, status codes, and failures | Planned |
| 6 | Deployment and canary health gate | Compare a small canary group against baseline signals before a rollout continues | Planned |
| 7 | Incident timeline and postmortem helper | Convert timestamped events into a clear incident timeline and follow-up list | Planned |
| 8 | TLS certificate expiry monitor | Find certificates nearing expiry without exposing private keys | Planned |
| 9 | Backup and restore verification | Check backup freshness and validate a restore in a disposable test location | Planned |
| 10 | Capacity and disk-growth forecaster | Use historical measurements to estimate capacity risk and show assumptions | Planned |

## Vendor tools and licensing

Project 2 uses Supermicro SuperDoctor 5 (SD5). SD5 is made by Supermicro, not Broadcom. Supermicro says no license key is required; that does not make SD5 open-source or allow us to redistribute its installer. This repository will contain our own reader and reporting code. Get SD5 directly from Supermicro and check the version and hardware support for the target system.

Project 3 covers Broadcom MegaRAID. Broadcom documents LSI Storage Authority and StorCLI as management options. StorCLI is vendor-licensed software, not an OSI open-source project. Download it directly from Broadcom and follow its terms. Do not commit vendor tools, drivers, firmware images, credentials, or real production reports here.

## Safe working style

- Begin with read-only collection and inspect the output.
- Keep host reports local; they can contain asset and network identifiers.
- Test on a lab system before using anything in production.
- Treat updates and hardware changes as separate, explicitly approved maintenance work with a target, preview, backup, maintenance window, and rollback plan.
- Prefer vendor documentation and supported commands.

## References

- [Supermicro SD5 downloads](https://www.supermicro.com/en/support/resources/downloadcenter/smsdownload?mlg=0) · [SD5 download FAQ](https://www.supermicro.com/en/support/faqs/faq.php?faq=21423) · [SD5 interfaces overview](https://www.supermicro.com/en/support/manuals/product/system/sys-e100-14am/Content/software/superdoctor-5.htm)
- [Broadcom MegaRAID monitoring guidance](https://www.broadcom.com/support/knowledgebase/1211161493922/snmp-support-for-megaraid) · [StorCLI manual](https://docs.broadcom.com/doc/12352476) · [firmware update guidance](https://www.broadcom.com/support/knowledgebase/1211161498288/what-do-i-need-to-do-to-upgrade-the-firmware-on-my-lsi-megaraid-)
