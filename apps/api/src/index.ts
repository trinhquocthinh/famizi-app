import { createApiServer } from "@src/server.js";

const DEFAULT_PORT = 3000;
const port = Number(process.env.PORT ?? DEFAULT_PORT);

const server = createApiServer();
server.listen(port);

// Tắt êm khi nhận SIGTERM từ container runtime
process.on("SIGTERM", () => {
  server.close(() => {
    process.exit(0);
  });
});
