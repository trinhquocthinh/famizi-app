import { createServer, type Server } from "node:http";
import { HEALTH_PATH } from "@src/health.js";

// Tạo HTTP server tối thiểu cho mốc M0; sẽ thay bằng Hono ở E1
export function createApiServer(): Server {
  return createServer((req, res) => {
    let pathname: string;
    try {
      pathname = new URL(req.url ?? "/", "http://localhost").pathname;
    } catch {
      res.writeHead(400, { "content-type": "application/json; charset=utf-8" });
      res.end(JSON.stringify({ error: "BAD_REQUEST" }));
      return;
    }

    if (req.method === "GET" && pathname === HEALTH_PATH) {
      res.writeHead(200, { "content-type": "application/json; charset=utf-8" });
      res.end(JSON.stringify({ status: "ok" }));
      return;
    }

    res.writeHead(404, { "content-type": "application/json; charset=utf-8" });
    res.end(JSON.stringify({ error: "NOT_FOUND" }));
  });
}
