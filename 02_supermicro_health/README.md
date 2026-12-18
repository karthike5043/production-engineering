# Project 2: Supermicro Server Health with SuperDoctor 5

## The use case

Collect health signals from a supported Supermicro server and turn them into a small, readable status report: temperature, fan and power-supply health, system availability, and selected OS services. The learning goal is to distinguish hardware telemetry from operating-system health and explain what each signal can and cannot tell us.

## Important product and license clarification

SuperDoctor 5 (SD5) is a **Supermicro** tool, not a Broadcom tool. Supermicro provides SD5 downloads, documentation, and release notes. Its download page says no license key is required; that statement does not make the product open-source or grant rights to redistribute its code or installer. This portfolio can contain our own scripts and parser, but will not bundle the SD5 installer. Obtain SD5 from Supermicro and check the vendor terms, supported system, and version for the target server.

## Planned implementation

1. Start with a sample health report or CLI output collected from a lab Supermicro server.
2. Write a parser that converts only documented fields into normalized JSON.
3. Add a health summary with the original signal, status, and timestamp visible for each result.
4. Add optional alert thresholds after we understand the supported sensor names and ranges.

The first version will read collected output and will not change BMC, BIOS, fans, power, or OS configuration. Do not place IPMI passwords, private keys, or production hardware reports in Git.

## References

- [Supermicro Server Management Software resources and SD5 downloads](https://www.supermicro.com/en/support/resources/downloadcenter/smsdownload?mlg=0)
- [Supermicro FAQ: where to download SuperDoctor 5](https://www.supermicro.com/en/support/faqs/faq.php?faq=21423)
- [Supermicro manual: SD5 command-line and web interfaces](https://www.supermicro.com/en/support/manuals/product/system/sys-e100-14am/Content/software/superdoctor-5.htm)

