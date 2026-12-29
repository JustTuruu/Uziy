import { describe, expect, it } from "vitest";
import {
  formatVoucherCode,
  marketDay,
  parseVoucherCode,
  voucherCountError,
  voucherOfferError,
} from "./voucher";

/** 17:30 UTC on the 26th is already the 27th in Ulaanbaatar. */
const NOW = new Date("2026-12-26T17:30:00Z");

describe("voucher offer", () => {
  const offer = { title: "1 кофе үнэгүй", terms: "", validUntil: "2027-01-31" };

  it("accepts a title and a usable date; the terms are optional", () => {
    expect(voucherOfferError(offer, NOW)).toBeNull();
  });

  it("asks for what is missing", () => {
    expect(voucherOfferError({ ...offer, title: "  " }, NOW)).toMatch(/юу өгөхөө/);
    expect(voucherOfferError({ ...offer, validUntil: "" }, NOW)).toMatch(/хүчинтэйг сонгоно уу/);
  });

  it("keeps the date between 7 and 730 days ahead, counted in Ulaanbaatar", () => {
    expect(marketDay(0, NOW)).toBe("2026-12-27");
    expect(voucherOfferError({ ...offer, validUntil: "2027-01-02" }, NOW)).toMatch(/7–730/);
    expect(voucherOfferError({ ...offer, validUntil: "2027-01-03" }, NOW)).toBeNull();
    expect(voucherOfferError({ ...offer, validUntil: marketDay(730, NOW) }, NOW)).toBeNull();
    expect(voucherOfferError({ ...offer, validUntil: marketDay(731, NOW) }, NOW)).toMatch(/7–730/);
  });

  it("needs between one and a million vouchers", () => {
    for (const ok of ["1", "200", "1000000"]) expect(voucherCountError(ok)).toBeNull();
    for (const bad of ["", "0", "1000001"]) expect(voucherCountError(bad)).not.toBeNull();
  });
});

describe("voucher number", () => {
  it.each(["48271935", "UZ 4827 1935", "uz48271935", " 4827-1935 "])("reads %s", (typed) => {
    expect(parseVoucherCode(typed)).toBe("48271935");
  });

  it.each(["", "UZ", "4827193", "482719355", "4827193a"])("refuses %s", (typed) => {
    expect(parseVoucherCode(typed)).toBeNull();
  });

  it("prints the number as the ticket does", () => {
    expect(formatVoucherCode("48271935")).toBe("UZ 4827 1935");
  });
});
