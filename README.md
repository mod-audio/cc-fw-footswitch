Control Chain - Footswitch Extension Firmware
---

Source code for the Control Chain Footswitch Extension.

### Four independent switches

The default build honors the saved page count. To keep all four switches
assignable even when two or three pages were saved, run
`make FOUR_SWITCHES=1`. The output is `out-four/footswitch.bin` and the
welcome screen shows `4-SW`. This build reports one page, keeps Chain ID
editable, and leaves the saved page count untouched. The default build
in `out/` can still use that setting. Both builds use the same protocol.
