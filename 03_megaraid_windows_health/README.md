# Project 3: MegaRAID Health on Windows

## The use case

Build a Windows-side health report for a Broadcom MegaRAID controller. The first version will summarize controller state, virtual-drive state, physical-drive state, cache/battery status, temperature where supported, and recent controller events. This is a storage-health project; it is separate from the general Windows/firmware inventory in Project 1.

## Tools and licensing

Broadcom documents LSI Storage Authority (LSA) and StorCLI as management options for MegaRAID. StorCLI is a vendor-licensed binary distributed by Broadcom; its download agreement is not an OSI open-source license. We can keep our PowerShell wrapper and output parser open in this repository, while each user downloads StorCLI from Broadcom and accepts the vendor terms. Do not commit StorCLI, LSA, drivers, firmware images, or license files here.

## Planned implementation

1. Detect whether the approved StorCLI executable is present without downloading or installing it.
2. Use documented, read-only `show` commands and preserve the raw command output locally for troubleshooting.
3. Parse a small set of fields into a timestamped JSON report, redacting serial numbers by default.
4. Compare the report with a later run to show newly degraded drives or virtual disks.

The initial tool will not create/delete virtual drives, initialize or clear disks, change controller settings, or flash firmware. Firmware upgrades require controller-specific release notes, compatibility checks, a verified backup, a maintenance window, and a separate human-run procedure.

## References

- [Broadcom MegaRAID monitoring guidance: LSA and StorCLI](https://www.broadcom.com/support/knowledgebase/1211161493922/snmp-support-for-megaraid)
- [Broadcom StorCLI reference manual](https://docs.broadcom.com/doc/12352476)
- [Broadcom firmware-upgrade guidance for MegaRAID](https://www.broadcom.com/support/knowledgebase/1211161498288/what-do-i-need-to-do-to-upgrade-the-firmware-on-my-lsi-megaraid-)

