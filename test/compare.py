"""Compare the TradingView export with the MT5 output, bar by bar. Usage: python compare.py tv.csv mt5.csv"""
import sys, datetime as dt
N = ["open","high","low","close","fast_ema","slow_ema","atr","rsi","htf_ema","stop_line","direction","signal","target"]
read = lambda p: [[float(x) for x in l.split(",")] for l in open(p).read().split("\n") if l.strip()]
A, B = read(sys.argv[1]), read(sys.argv[2]); nan = lambda x: x != x
day = lambda t: dt.datetime.fromtimestamp(t, dt.timezone.utc).strftime("%Y-%m-%d %H:%M")
assert len(A) == len(B) and all(a[0] == b[0] for a, b in zip(A, B)), "bars do not line up"
print(len(A), "bars", day(A[0][0]), "to", day(A[-1][0]), "UTC")
for j, n in enumerate(N, 1):
    both = [(i, abs(a[j]-b[j])) for i, (a, b) in enumerate(zip(A, B)) if not nan(a[j]) and not nan(b[j])]
    only = [i for i, (a, b) in enumerate(zip(A, B)) if nan(a[j]) != nan(b[j])]
    m = max(both, key=lambda x: x[1]); off = [i for i, d in both if d > 0.0005]
    print(f"{n:10} compared {len(both):5}  max diff {m[1]:.8f} at bar {m[0]:5}  over 0.0005: {len(off):4} last {off[-1] if off else '-':>5}  on one side only: {len(only)} {only[:1]}..{only[-1:]}")
sa = {a[0]: a[12] for a in A if a[12]}; sb = {b[0]: b[12] for b in B if b[12]}
print("signals TV", len(sa), "MT5", len(sb), "same bar and direction", sum(sb.get(t) == s for t, s in sa.items()))
idx = {a[0]: i for i, a in enumerate(A)}
for t in sorted(set(sa) ^ set(sb)): i = idx[t]; print("  differs", i, day(t), "TV", A[i][8:], "MT5", B[i][8:])
