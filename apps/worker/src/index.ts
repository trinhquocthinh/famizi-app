// shortcut: chưa có job pg-boss, thay ở E1
const keepAliveTimer = setInterval(() => {}, 60_000);

process.on("SIGTERM", () => {
  clearInterval(keepAliveTimer);
  process.exit(0);
});
