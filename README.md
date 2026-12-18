# Vertex Trend Levels: a TradingView indicator and its MT5 version

A small sample by [Vertex Algorithms](https://vertexalgorithms.com) that shows how we move an indicator from Pine Script to MetaTrader 5. On the same price bars, both versions gave the same 154 signals across 11,724 hourly bars. See [test/RESULTS.md](test/RESULTS.md).

It is a demonstration of a conversion, not a trading recommendation.

## What it does

- Two moving averages and an ATR stop line that follows the trend
- A long or short signal when the stop line changes side, filtered by a 4-hour average, RSI and New York trading hours
- A stop and a target for each signal

## Files

- `TradingView/VertexTrendLevels.pine`: the original, Pine Script v6
- `MT5/VertexTrendLevels.mq5`: the MT5 version
- `test/`: the scripts used for the comparison, and the results

## Use it in MT5

1. In MetaTrader 5, choose File, then Open Data Folder. Copy `VertexTrendLevels.mq5` into `MQL5/Indicators`.
2. Open it in MetaEditor and press Compile.
3. Attach it to a chart of 4 hours or less.
4. Set "Broker server: hours ahead of UTC in winter" and the clock-change rule for your broker. The signal hours and the 4-hour filter depend on them.

## Account lock

Two lines near the top control who can run a compiled copy: `VTX_ACCOUNTS` (account numbers, empty for everyone) and `VTX_EXPIRES` (end date). Give customers the compiled `.ex5` file, not the source. No lock is unbreakable.

## Licence

MIT. No guarantee of any kind. Trading carries a risk of loss.
