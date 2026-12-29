import { render, screen, waitFor } from "@testing-library/react";
import userEvent from "@testing-library/user-event";
import { afterEach, describe, expect, it, vi } from "vitest";
import { ApiError, auth, voucherApi, type CompanyVoucher } from "@company/lib/api";
import VouchersPage from "./vouchers-page";

const router = { replace: vi.fn(), push: vi.fn(), refresh: vi.fn() };
vi.mock("@shared/navigation", async (importOriginal) => ({
  ...(await importOriginal<typeof import("@shared/navigation")>()),
  useRouter: () => router,
}));

function aVoucher(over: Partial<CompanyVoucher> = {}): CompanyVoucher {
  return {
    code: "48271935",
    title: "1 кофе үнэгүй",
    terms: "Дурын салбарт",
    campaignId: 7,
    campaignTitle: "Кофены судалгаа",
    validUntil: "2027-01-31",
    status: "ACTIVE",
    usedAt: null,
    ...over,
  };
}

const field = () => screen.getByLabelText("Тасалбарын дугаар");
const useButton = () => screen.queryByRole("button", { name: "Ашигласан болгох" });

afterEach(() => vi.restoreAllMocks());

describe("Voucher counter", () => {
  it("checks a scanned number, uses it once and is ready for the next customer", async () => {
    const check = vi.spyOn(voucherApi, "check").mockResolvedValue(aVoucher());
    const use = vi
      .spyOn(voucherApi, "use")
      .mockResolvedValue(aVoucher({ status: "USED", usedAt: "2026-12-26T10:00:00Z" }));
    render(<VouchersPage />);

    await userEvent.type(field(), "UZ 4827 1935{Enter}");

    expect(check).toHaveBeenCalledWith("48271935");
    expect(await screen.findByText("1 кофе үнэгүй")).toBeInTheDocument();
    expect(screen.getByText("Хүчинтэй")).toBeInTheDocument();
    expect(screen.getByText("2027.01.31 хүртэл")).toBeInTheDocument();
    expect(use).not.toHaveBeenCalled();

    await userEvent.click(useButton()!);

    expect(use).toHaveBeenCalledWith("48271935");
    expect(await screen.findByText(/Амжилттай ашиглалаа/)).toBeInTheDocument();
    expect(useButton()).not.toBeInTheDocument();
    expect(field()).toHaveValue("");
    await waitFor(() => expect(field()).toHaveFocus());
  });

  it.each([
    ["USED", /Дахин өгөхгүй/],
    ["EXPIRED", /хугацаа дууссан байна/],
  ] as const)("does not offer to use a voucher that is %s", async (status, verdict) => {
    vi.spyOn(voucherApi, "check").mockResolvedValue(aVoucher({ status, usedAt: "2026-12-20T10:00:00Z" }));
    render(<VouchersPage />);

    await userEvent.type(field(), "48271935{Enter}");

    expect(await screen.findByText(verdict)).toBeInTheDocument();
    expect(useButton()).not.toBeInTheDocument();
  });

  it("explains a number that cannot be a voucher without asking the server", async () => {
    const check = vi.spyOn(voucherApi, "check");
    render(<VouchersPage />);

    await userEvent.type(field(), "123{Enter}");

    expect(screen.getByRole("alert")).toHaveTextContent("8 оронтой");
    expect(check).not.toHaveBeenCalled();
  });

  it("takes the old ticket off the screen when the next number is unknown", async () => {
    vi.spyOn(voucherApi, "check")
      .mockResolvedValueOnce(aVoucher())
      .mockRejectedValueOnce(new ApiError("Ийм дугаартай тасалбар танай компанид алга байна", 404, null));
    render(<VouchersPage />);

    await userEvent.type(field(), "48271935{Enter}");
    await screen.findByText("1 кофе үнэгүй");
    await userEvent.type(field(), "11111111{Enter}");

    expect(await screen.findByRole("alert")).toHaveTextContent("алга байна");
    expect(screen.queryByText("1 кофе үнэгүй")).not.toBeInTheDocument();
  });

  it("says why when somebody else used it between the check and the press", async () => {
    vi.spyOn(voucherApi, "check").mockResolvedValue(aVoucher());
    vi.spyOn(voucherApi, "use").mockRejectedValue(new ApiError("Энэ тасалбарыг аль хэдийн ашигласан байна", 409, null));
    render(<VouchersPage />);

    await userEvent.type(field(), "48271935{Enter}");
    await userEvent.click(await screen.findByRole("button", { name: "Ашигласан болгох" }));

    expect(await screen.findByRole("alert")).toHaveTextContent("аль хэдийн");
    expect(screen.queryByText(/Амжилттай/)).not.toBeInTheDocument();
  });

  it("sends an expired session to the login page", async () => {
    vi.spyOn(voucherApi, "check").mockRejectedValue(new ApiError("x", 401, null));
    const clear = vi.spyOn(auth, "clear");
    render(<VouchersPage />);

    await userEvent.type(field(), "48271935{Enter}");

    await waitFor(() => expect(router.replace).toHaveBeenCalledWith("/login"));
    expect(clear).toHaveBeenCalled();
  });
});
