import { request } from "node:http";
import type { AddressInfo } from "node:net";
import { afterEach, describe, expect, it } from "vitest";
import { createApiServer } from "@src/server.js";

// Gửi nguyên request-target để tránh fetch chuẩn hoá URL
const requestInvalidTarget = (baseUrl: string) => {
  return new Promise<{
    status: number | undefined;
    contentType: string | undefined;
    body: string;
  }>((resolve, reject) => {
    const req = request(baseUrl, { path: "//a:99999/x" }, (res) => {
      let body = "";
      res.setEncoding("utf8");
      res.on("data", (chunk: string) => {
        body += chunk;
      });
      res.on("end", () => {
        resolve({
          status: res.statusCode,
          contentType: res.headers["content-type"],
          body,
        });
      });
      res.on("error", reject);
    });
    req.on("error", reject);
    req.end();
  });
};

describe("createApiServer", () => {
  const servers: Array<ReturnType<typeof createApiServer>> = [];

  afterEach(async () => {
    await Promise.all(
      servers.splice(0).map(
        (server) =>
          new Promise<void>((resolve, reject) => {
            server.close((error) => {
              if (error) {
                reject(error);
                return;
              }
              resolve();
            });
          }),
      ),
    );
  });

  const startTestServer = async (): Promise<string> => {
    const server = createApiServer();
    servers.push(server);
    await new Promise<void>((resolve) => {
      server.listen(0, "127.0.0.1", () => resolve());
    });
    const address = server.address() as AddressInfo;
    return `http://127.0.0.1:${address.port}`;
  };

  it("trả 200 JSON cho GET /api/health", async () => {
    const baseUrl = await startTestServer();
    const response = await fetch(`${baseUrl}/api/health`);

    expect(response.status).toBe(200);
    expect(response.headers.get("content-type")).toContain("application/json");
    expect(await response.json()).toEqual({ status: "ok" });
  });

  it("trả 400 JSON cho request-target lỗi và tiếp tục phục vụ health", async () => {
    const baseUrl = await startTestServer();
    const response = await requestInvalidTarget(baseUrl);

    expect(response.status).toBe(400);
    expect(response.contentType).toBe("application/json; charset=utf-8");
    expect(JSON.parse(response.body)).toEqual({ error: "BAD_REQUEST" });

    const health = await fetch(`${baseUrl}/api/health`);
    expect(health.status).toBe(200);
    expect(await health.json()).toEqual({ status: "ok" });
  });

  it("trả 404 JSON cho đường dẫn khác", async () => {
    const baseUrl = await startTestServer();
    const response = await fetch(`${baseUrl}/khong-ton-tai`);

    expect(response.status).toBe(404);
    expect(response.headers.get("content-type")).toContain("application/json");
    expect(await response.json()).toEqual({ error: "NOT_FOUND" });
  });

  it("trả 404 JSON khi gọi phương thức khác GET vào /api/health", async () => {
    const baseUrl = await startTestServer();
    const response = await fetch(`${baseUrl}/api/health`, { method: "POST" });

    expect(response.status).toBe(404);
    expect(await response.json()).toEqual({ error: "NOT_FOUND" });
  });
});
