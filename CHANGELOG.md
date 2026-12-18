# Changelog

## v2.6.4 – first open-source release (2026-12-18)

Aysa Trade is now open source under the GPL-3.0. Earlier versions were released only as a compiled file on [aysatrade.ir](https://aysatrade.ir).

Changes in v2.6.4:
- **Fix:** text and objects of other indicators (for example session labels) could be drawn on top of the dashboard. The dashboard now stays on top.
- **Draw trade (pencil):** turns off after every order placed from the panel, and by itself after 60 seconds unused, so a later drag cannot open an unwanted trade. Pressing the mouse on the EA's boxes on the chart moves the box instead of starting Draw trade.
- **Fix:** the Fn button did nothing while a trade or order was open on the symbol. Fn now shows and hides the management buttons in every case (they turn on automatically when a trade opens).
