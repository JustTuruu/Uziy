import type { BadgeTone } from "@uziy/ui";
import { formatNumber } from "@shared/format";
import type { RewardKind } from "@shared/reward";
import type { CompanyVoucher } from "./api";
import { parseIntInput } from "./utils";

/** The voucher rules of a campaign and of the counter where vouchers are used. Mirrors the backend's VoucherOfferRule. */

export const REWARD_KIND_OPTIONS = [
  { value: "MONEY", label: "Мөнгө" },
  { value: "MONEY_AND_VOUCHER", label: "Мөнгө + тасалбар" },
  { value: "VOUCHER", label: "Зөвхөн тасалбар" },
] as const satisfies readonly { value: RewardKind; label: string }[];

export const MIN_DAYS_AHEAD = 7;
export const MAX_DAYS_AHEAD = 730;
export const MAX_VOUCHERS = 1_000_000;
export const MAX_TITLE_LENGTH = 80;
export const MAX_TERMS_LENGTH = 300;

/** Raw text of the voucher fields, as typed. */
export interface VoucherFieldsValue {
  title: string;
  terms: string;
  /** "2027-01-31", as a date input gives it; empty until picked. */
  validUntil: string;
}

export const EMPTY_VOUCHER_FIELDS: VoucherFieldsValue = { title: "", terms: "", validUntil: "" };

const MARKET_ZONE = "Asia/Ulaanbaatar";
const DAY_MS = 86_400_000;

/** `days` from today in Ulaanbaatar, as "2027-01-31" (en-CA prints ISO days). ISO days compare as plain text. */
export function marketDay(days: number, now: Date = new Date()): string {
  return new Intl.DateTimeFormat("en-CA", { timeZone: MARKET_ZONE }).format(new Date(now.getTime() + days * DAY_MS));
}

/** Why the offer cannot be used yet; null when it can. */
export function voucherOfferError(value: VoucherFieldsValue, now: Date = new Date()): string | null {
  if (!value.title.trim()) return "Тасалбараар юу өгөхөө бичнэ үү";
  if (!value.validUntil) return "Тасалбар хэдийг хүртэл хүчинтэйг сонгоно уу";
  if (value.validUntil < marketDay(MIN_DAYS_AHEAD, now) || value.validUntil > marketDay(MAX_DAYS_AHEAD, now)) {
    return `Хүчинтэй хугацаа өнөөдрөөс хойш ${MIN_DAYS_AHEAD}–${MAX_DAYS_AHEAD} хоногийн дотор байх ёстой`;
  }
  return null;
}

/** Why the voucher-only count is not allowed; null when it is. */
export function voucherCountError(countText: string): string | null {
  const count = parseIntInput(countText);
  return count >= 1 && count <= MAX_VOUCHERS ? null : `Тасалбарын тоо 1–${formatNumber(MAX_VOUCHERS)} байх ёстой`;
}

const CODE = /^\d{8}$/;

/** The number a customer shows, typed or scanned ("UZ 4827 1935"), as the API takes it; null when it is not one. */
export function parseVoucherCode(typed: string): string | null {
  const digits = typed.trim().toUpperCase().replace(/^UZ|[\s-]/g, "");
  return CODE.test(digits) ? digits : null;
}

/** "48271935" → "UZ 4827 1935", as printed on the ticket. */
export function formatVoucherCode(code: string): string {
  return `UZ ${code.slice(0, 4)} ${code.slice(4)}`;
}

export const VOUCHER_STATUS: Record<CompanyVoucher["status"], { label: string; tone: BadgeTone }> = {
  ACTIVE: { label: "Хүчинтэй", tone: "success" },
  USED: { label: "Ашигласан", tone: "neutral" },
  EXPIRED: { label: "Хугацаа дууссан", tone: "danger" },
};
