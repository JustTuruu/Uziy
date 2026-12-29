import { afterEach, beforeEach, describe, expect, it, vi } from "vitest";
import { auth } from "./api";

describe("companyApi — campaign creation, status", () => {
  const originalFetch = globalThis.fetch;
  let calls: { url: string; init: RequestInit }[] = [];

  function respondWith(status: number, body: unknown) {
    calls = [];
    globalThis.fetch = vi.fn(async (url: RequestInfo | URL, init?: RequestInit) => {
      calls.push({ url: String(url), init: init ?? {} });
      return new Response(JSON.stringify(body), {
        status,
        headers: { "content-type": "application/json" },
      });
    }) as typeof fetch;
  }

  beforeEach(() => auth.setToken("company-tok"));
  afterEach(() => {
    globalThis.fetch = originalFetch;
    window.localStorage.clear();
  });

  const baseBody = {
    title: "Шинэ 5G багц",
    hasVideo: false,
    videoUrl: "",
    durationSeconds: 0,
    targetGender: "ALL" as const,
    minAge: 18,
    maxAge: 45,
    targetCity: "ALL",
    totalBudget: 1_000_000,
    rewardKind: "MONEY" as const,
    questions: [
      { prompt: "Та 5G ашигладаг уу?", type: "TEXT" as const, options: [], required: true },
    ],
  };

  it("create() POSTs the budget + targetViewers and no costPerView", async () => {
    respondWith(200, { id: 7, status: "PENDING" });
    const { companyApi } = await import("./api");

    const res = await companyApi.create({ ...baseBody, targetViewers: 1_000 });

    expect(calls[0].url).toMatch(/\/company\/campaigns$/);
    expect(calls[0].init.method).toBe("POST");
    const sent = JSON.parse(calls[0].init.body as string);
    expect(sent.totalBudget).toBe(1_000_000);
    expect(sent.targetViewers).toBe(1_000);
    expect(sent).not.toHaveProperty("rewardPerUser");
    expect(sent).not.toHaveProperty("costPerView");
    expect(res.status).toBe("PENDING");
  });

  it("voucherApi checks and uses a voucher by its bare digits", async () => {
    respondWith(200, { code: "48271935", status: "USED" });
    const { voucherApi } = await import("./api");

    await voucherApi.check("48271935");
    await voucherApi.use("48271935");
    await voucherApi.stats(7);

    expect(calls.map((c) => [c.init.method ?? "GET", new URL(c.url).pathname])).toEqual([
      ["GET", "/company/vouchers/48271935"],
      ["POST", "/company/vouchers/48271935/use"],
      ["GET", "/company/campaigns/7/voucher-stats"],
    ]);
  });

  it("create() can drive pricing by rewardPerUser instead", async () => {
    respondWith(200, { id: 8 });
    const { companyApi } = await import("./api");

    await companyApi.create({ ...baseBody, rewardPerUser: 500 });

    const sent = JSON.parse(calls[0].init.body as string);
    expect(sent.rewardPerUser).toBe(500);
    expect(sent).not.toHaveProperty("targetViewers");
  });

  it("setStatus() PATCHes the status as a query parameter", async () => {
    respondWith(200, { id: 5, status: "PAUSED" });
    const { companyApi } = await import("./api");

    await companyApi.setStatus(5, "PAUSED");

    expect(calls[0].url).toMatch(/\/company\/campaigns\/5\/status\?status=PAUSED$/);
    expect(calls[0].init.method).toBe("PATCH");
  });
});
