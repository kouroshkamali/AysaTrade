# Changelog

## v2.6.7 – virtual pending orders and chart boxes (2026-12-31)

**Virtual pending orders**
- **New:** *Pending expiry (min)* on the Guard page now applies to virtual pending orders too. The order is deleted at its expiry even while it is being retried or Algo Trading is off, and the reason is written to the Experts tab.
- **Fix:** a virtual Limit order is deleted when the price is already past its SL. While less than half of the SL distance is left, it waits instead of opening right next to its SL.
- **Fix:** the reason why a virtual order is waiting is logged at once. After several refused attempts it could take minutes to appear.
- **Fix:** a virtual Stop order without an SL now waits too when the price is far past it (more than 30% of an average H1 candle). A virtual Stop also waits when the price is already past its TP.
- **Fix:** when the prop-firm guard has blocked trading, the reason for deleting a triggered virtual order is logged.

**Boxes on the chart**
- **Fix:** the boxes of trades and orders no longer move sideways by themselves. An order takes the exact place of the Lines box, and a triggered order stays where it was until you move it.
- **New:** the Lines tool opens at a free place, so it does not cover the boxes of other trades and orders.

**When updating**
- v2.6.7 was published twice on 2026-12-31. If you downloaded it earlier that day, download it again: the first file was 717,954 bytes.
- The expiry is set when the order is placed. Virtual orders placed with an older version are kept, without an expiry.
- Running the EA on several charts? Update all of them: older versions do not know the new virtual orders.

## v2.6.6 – trailing and breakeven per trade (2026-12-23)

- **New:** trailing and breakeven can be switched off for a single trade. In the trade's **...** menu the *Trailing Stop* and *Break Even* rows now have three states: **Global** (follows the button on the page), **On** and **Off**. Before, this was not possible while the general button was on.
- The first click on *Global* always reverses what happens now. *Off* is kept after a restart, and the SL stays at its last price.
- **Fix:** the menu showed *Global* as active for trades that the symbol / magic filter of the Close page leaves out. It now shows *Global off*.
- The Emergency Auto Pilot is separate: while it is on it still moves the SL, and the panel tells you so when you choose *Off*.
- Running the EA on several charts? Update all of them: older versions read *Off* as *On*.

## v2.6.5 – reliability release (2026-12-22)

A full review of the source code. Updating is recommended, especially if you use hidden (virtual) SL / TP, Smart SL or the prop-firm guard.

**Stop loss and trailing**
- **Fix:** Smart SL counts only a candle that closed after the SL was last moved. Together with trailing or breakeven it could close a trade too early.
- **Fix:** MA, SAR, ATR and Fractal trailing, and the SL = ATR button, stopped working after the chart's timeframe was changed.
- **Fix:** a hidden SL / TP whose close is refused is retried and reported, and hitting a hidden level is reported too. Pressing Hide again no longer clears a hidden level.
- **Limit trailing** is now one-way: a Buy Limit only moves up and a Sell Limit only moves down. Before, the order also ran away from an approaching price and was hardly ever filled.

**Orders and partial closes**
- **Fix:** a partial close never closes the whole trade instead. If the volume cannot be divided, nothing is closed and a message appears.
- **Confirm orders:** press the same button a second time within 8 seconds. The old pop-up window stopped the EA, and with it hidden SLs, while it was open.
- **OCO:** if the second order is refused, the first one is deleted too; the other order's link is kept until it is really deleted.
- **Virtual pending orders** check the spread, lot and trades-per-day limits again when they trigger. A virtual Stop is not opened when price has already gone far past it.
- Prices are rounded to the symbol's real tick size, and symbol names can be typed in upper or lower case.

**Prop-firm guard and limits**
- **Fix:** on the day of a deposit the start-of-day balance was wrong, so the daily loss limit did not work that day. Deposits and withdrawals no longer count as trading results.
- **New:** an Unlock button (press twice) on the Prop page while trading is locked.
- **Fix:** the total profit / loss limits work for every symbol that has a panel when *All symbols* is off, and a refused close is retried.
- **Emergency Auto Pilot:** the time action runs only when its time comes after you turned it on or changed it.

**Several charts and start-up**
- **Fix:** when two panels changed data at the same moment, one could overwrite the other's hidden SL. Changes are now merged.
- **Safety:** after MetaTrader starts, nothing is closed or cleaned up until the account is loaded and the connection is steady.

**Other**
- Telegram messages wait in a queue and are sent again after a failure.
- The Stats page counts each position once, including its partial closes and costs.
- Several smaller fixes.

## v2.6.4 – first open-source release (2026-12-18)

Aysa Trade is now open source under the GPL-3.0. Earlier versions were released only as a compiled file on [aysatrade.ir](https://aysatrade.ir).

Changes in v2.6.4:
- **Fix:** text and objects of other indicators (for example session labels) could be drawn on top of the dashboard. The dashboard now stays on top.
- **Draw trade (pencil):** turns off after every order placed from the panel, and by itself after 60 seconds unused, so a later drag cannot open an unwanted trade. Pressing the mouse on the EA's boxes on the chart moves the box instead of starting Draw trade.
- **Fix:** the Fn button did nothing while a trade or order was open on the symbol. Fn now shows and hides the management buttons in every case (they turn on automatically when a trade opens).
