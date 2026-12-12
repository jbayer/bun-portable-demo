// Tiny stand-in for Matt's event-loop-monitor: report runtime info and
// measure event-loop lag for a moment, then exit.
const start = performance.now();
let ticks = 0;
let worstLag = 0;
let last = performance.now();
const timer = setInterval(() => {
  const now = performance.now();
  worstLag = Math.max(worstLag, now - last - 10);
  last = now;
  if (++ticks === 20) {
    clearInterval(timer);
    console.log(JSON.stringify({
      bun: Bun.version,
      platform: `${process.platform}-${process.arch}`,
      ticks,
      worstLagMs: Number(worstLag.toFixed(2)),
      elapsedMs: Math.round(performance.now() - start),
    }));
  }
}, 10);
