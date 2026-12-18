# Signal comparison: TradingView and MT5

Tested on 18 December 2026 with the default settings on 1-hour charts.

| | OANDA:XAUUSD | OANDA:EURUSD |
|---|---|---|
| First closed bar (UTC) | 1 Jan 2026 23:00 | 1 Jan 2026 22:00 |
| Last closed bar (UTC) | 18 Dec 2026 06:00 | 18 Dec 2026 06:00 |
| Closed bars compared | 5,715 | 6,009 |
| Signals on TradingView | 71 | 83 |
| Signals on MT5 | 71 | 83 |
| Same bar, direction, stop and target | 71 | 83 |
| Largest difference in any value | none at 8 decimals | none at 8 decimals |

Values compared on every bar: fast EMA, slow EMA, ATR, RSI, 4-hour EMA, stop line, direction, signal and target.

## How it was done

1. The Pine script ran on TradingView and printed every closed bar with its values to Pine Logs.
2. The same bars were loaded into MetaTrader 5 as a custom symbol, and the compiled indicator ran on them.
3. `compare.py` compared the two files bar by bar.

## The mistake this test caught

The first version assumed gold's 4-hour bars start at 18:00 New York time. TradingView starts them at 17:00. That changed the 4-hour filter and gave MT5 one extra signal (72 instead of 71). It was corrected, then checked on EURUSD, which had not been used to find the problem.

## Other tests (gold data)

- Bars moved to broker server time (UTC+2 in winter, UTC+3 in summer): same 71 signals.
- The last 150 bars sent one at a time, half-formed first, as on a live chart: same values.
- Licence lock: worked on a listed account, refused an account that was not listed, refused after the expiry date.

## Not tested

- A broker's own price feed. Prices differ between brokers, so some signals will differ too.
- MT4, other timeframes, other settings, and brokers that use a different clock rule.
- Whether the signals make money. This compares two programs. It is not a trading result.

The price bars themselves are not included, because they belong to the data provider.
