import { fireEvent, render, screen, waitFor } from "@testing-library/react";
import userEvent from "@testing-library/user-event";
import { afterEach, beforeEach, describe, expect, it, vi } from "vitest";
import {
  ApiError,
  auth,
  companyApi,
  platformSettingsApi,
  type Campaign,
  type CreateCampaignBody,
} from "@company/lib/api";
import { AGE_RANGE_TOO_NARROW_MESSAGE } from "@company/lib/targeting";
import { formatTugrik } from "@company/lib/utils";
import { marketDay } from "@company/lib/voucher";
import { aVoucherCampaign } from "@shared/test/fixtures";
import NewCampaignPage from "./new-campaign-page";

const replace = vi.fn();
const push = vi.fn();
// Stable object, like Next's real router — effects depend on it.
const router = { replace, push, refresh: vi.fn() };
vi.mock("@shared/navigation", async (importOriginal) => ({
  ...(await importOriginal<typeof import("@shared/navigation")>()),
  useRouter: () => router,
}));
// happy-dom cannot decode a video; the wizard only needs its length.
vi.mock("@company/lib/video", async (importOriginal) => ({
  ...(await importOriginal<typeof import("@company/lib/video")>()),
  readVideoDuration: vi.fn(async () => 30),
}));

const settings = {
  commissionPercent: 30,
  surveyCommissionPercent: 30,
  minRewardPerViewer: 100,
  updatedAt: "2026-09-28T10:00:00Z",
};

function serverCampaign(over: Partial<Campaign> = {}): Campaign {
  return {
    id: 77,
    title: "Хэрэглэгчийн судалгаа",
    videoUrl: "",
    durationSeconds: 0,
    hasVideo: false,
    targetGender: "ALL",
    minAge: 18,
    maxAge: 45,
    targetCity: "Улаанбаатар",
    totalBudget: 1_000_000,
    remainingBudget: 1_000_000,
    costPerView: 1_000,
    rewardPerUser: 700,
    targetViewers: 1_000,
    commissionPercent: 30,
    status: "PENDING",
    createdAt: "2026-09-28T10:00:00Z",
    thumbnailUrl: null,
    rewardKind: "MONEY",
    voucher: null,
    ...over,
  };
}

const next = () => screen.getByRole("button", { name: "Дараах" });

/** Walks a survey-only campaign from the type step to the budget step. */
async function toBudgetStep() {
  render(<NewCampaignPage />);
  await userEvent.click(screen.getByRole("button", { name: /Судалгаа зөвхөн/ }));
  await userEvent.type(screen.getByLabelText("Судалгааны гарчиг"), "Хэрэглэгчийн судалгаа");
  await userEvent.click(next()); // → targeting
  await userEvent.click(next()); // → budget
}

async function budgetToReview() {
  await userEvent.click(next()); // → survey
  await userEvent.type(screen.getByLabelText("Асуулт 1"), "Та манай үйлчилгээг ашигладаг уу?");
  await userEvent.type(screen.getByPlaceholderText("Хариулт 1"), "Тийм");
  await userEvent.type(screen.getByPlaceholderText("Хариулт 2"), "Үгүй");
  await userEvent.click(next()); // → review
}

beforeEach(() => {
  replace.mockReset();
  push.mockReset();
  vi.spyOn(auth, "getToken").mockReturnValue("company-tok");
});
afterEach(() => vi.restoreAllMocks());

describe("New campaign wizard — pricing and submission", () => {
  it("creates in VIEWERS mode, then shows that it waits for approval", async () => {
    vi.spyOn(platformSettingsApi, "get").mockResolvedValue(settings);
    const create = vi.spyOn(companyApi, "create").mockResolvedValue(serverCampaign());
    await toBudgetStep();
    const reward = await screen.findByLabelText(/Нэг үзэгчид олгох урамшуулал/);
    expect(reward).toHaveValue("700");
    expect(screen.queryByText(/Тооцоолсон үнэ/)).not.toBeInTheDocument();

    await budgetToReview();
    expect(screen.getByText("Хүрэх үзэгч").nextSibling).toHaveTextContent("1,000");
    expect(screen.queryByText(/шимтгэл/i)).not.toBeInTheDocument();
    expect(screen.getByText("Төлөх дүн").nextSibling).toHaveTextContent(
      formatTugrik(1_000_000),
    );

    await userEvent.click(screen.getByRole("button", { name: "Үүсгэх" }));

    expect(create).toHaveBeenCalledTimes(1);
    const body = create.mock.calls[0][0] as CreateCampaignBody & Record<string, unknown>;
    expect(body).toMatchObject({
      title: "Хэрэглэгчийн судалгаа",
      hasVideo: false,
      totalBudget: 1_000_000,
      targetViewers: 1_000,
    });
    expect(body).not.toHaveProperty("rewardPerUser");
    expect(body).not.toHaveProperty("costPerView");
    expect(body.questions).toEqual([
      {
        prompt: "Та манай үйлчилгээг ашигладаг уу?",
        type: "SINGLE_CHOICE",
        options: ["Тийм", "Үгүй"],
        required: true,
      },
    ]);

    // Last step: the campaign is in the moderation queue; nothing to pay here, no Back/Next bar.
    expect(await screen.findByText("Судалгаа шалгалтад илгээгдлээ")).toBeInTheDocument();
    for (const name of [/Буцах/, "Дараах", "Төлөх"]) {
      expect(screen.queryByRole("button", { name })).not.toBeInTheDocument();
    }
    expect(screen.getByRole("link", { name: "Судалгаа руу очих" })).toHaveAttribute(
      "href",
      "/campaigns/77",
    );
    expect(push).not.toHaveBeenCalled();
  });

  it("sends only rewardPerUser when the company drove the reward field", async () => {
    vi.spyOn(platformSettingsApi, "get").mockResolvedValue(settings);
    const create = vi
      .spyOn(companyApi, "create")
      .mockResolvedValue(
        serverCampaign({ totalBudget: 999_570, costPerView: 715, rewardPerUser: 500, targetViewers: 1_398 }),
      );

    await toBudgetStep();
    const reward = await screen.findByLabelText(/Нэг үзэгчид олгох урамшуулал/);
    await userEvent.clear(reward);
    await userEvent.type(reward, "500");
    expect(screen.getByLabelText(/Хүрэх үзэгчийн тоо/)).toHaveValue("1398");

    await budgetToReview();
    await userEvent.click(screen.getByRole("button", { name: "Үүсгэх" }));

    const body = create.mock.calls[0][0] as CreateCampaignBody & Record<string, unknown>;
    expect(body).toMatchObject({ totalBudget: 1_000_000, rewardPerUser: 500 });
    expect(body).not.toHaveProperty("targetViewers");
    // The last step shows the server-returned amount.
    expect(await screen.findByText(`Нийт дүн: ${formatTugrik(999_570)}`)).toBeInTheDocument();
  });

  it("sends a rating question with no typed options", async () => {
    vi.spyOn(platformSettingsApi, "get").mockResolvedValue(settings);
    const create = vi.spyOn(companyApi, "create").mockResolvedValue(serverCampaign());

    await toBudgetStep();
    await userEvent.click(next()); // → survey
    await userEvent.type(screen.getByLabelText("Асуулт 1"), "Үйлчилгээ ямар байсан бэ?");
    await userEvent.click(screen.getByRole("combobox", { name: "Хариултын төрөл" }));
    await userEvent.click(screen.getByRole("option", { name: /Үнэлгээ/ }));

    expect(screen.queryByPlaceholderText("Хариулт 1")).not.toBeInTheDocument();
    expect(screen.getByText(/Маш муу · Муу · Дунд · Сайн · Маш сайн гэсэн 5 төлөв/)).toBeInTheDocument();

    await userEvent.click(next()); // → review, no '2 хариулт' error
    await userEvent.click(screen.getByRole("button", { name: "Үүсгэх" }));

    const body = create.mock.calls[0][0] as CreateCampaignBody;
    expect(body.questions).toEqual([
      { prompt: "Үйлчилгээ ямар байсан бэ?", type: "RATING", options: [], required: true },
    ]);
  });

  it("previews a survey-only campaign with the survey default commission", async () => {
    vi.spyOn(platformSettingsApi, "get").mockResolvedValue({ ...settings, surveyCommissionPercent: 20 });
    await toBudgetStep();
    // 1,000,000 ₮ ÷ 1,000 viewers = 1,000 ₮ each; at 20 % the viewer gets 800 ₮.
    expect(await screen.findByLabelText(/Нэг үзэгчид олгох урамшуулал/)).toHaveValue("800");
  });

  it("blocks 'Дараах' on the budget step while pricing has an error", async () => {
    vi.spyOn(platformSettingsApi, "get").mockResolvedValue(settings);
    await toBudgetStep();
    const budget = await screen.findByLabelText(/Нийт төсөв/);
    await userEvent.clear(budget);
    await userEvent.type(budget, "500");
    expect(screen.getByRole("alert")).toHaveTextContent("Төсөв хэт бага байна");
    expect(next()).toBeDisabled();

    await userEvent.clear(budget);
    await userEvent.type(budget, "1000000");
    expect(next()).toBeEnabled();
  });

  it("shows a retryable error when the commission settings fail to load", async () => {
    const get = vi
      .spyOn(platformSettingsApi, "get")
      .mockRejectedValueOnce(new Error("Сүлжээний алдаа"))
      .mockResolvedValueOnce(settings);

    await toBudgetStep();
    expect(await screen.findByRole("alert")).toHaveTextContent("Сүлжээний алдаа");
    expect(next()).toBeDisabled();

    await userEvent.click(screen.getByRole("button", { name: "Дахин оролдох" }));
    expect(await screen.findByLabelText(/Хүрэх үзэгчийн тоо/)).toHaveValue("1000");
    expect(get).toHaveBeenCalledTimes(2);
    expect(next()).toBeEnabled();
  });

  it("keeps the company on the review step when the server rejects the price", async () => {
    vi.spyOn(platformSettingsApi, "get").mockResolvedValue(settings);
    vi.spyOn(companyApi, "create").mockRejectedValue(
      new ApiError("Нэг үзэгчид олгох урамшуулал хамгийн багадаа 150 ₮ байх ёстой", 400, null),
    );

    await toBudgetStep();
    await screen.findByLabelText(/Хүрэх үзэгчийн тоо/);
    await budgetToReview();
    await userEvent.click(screen.getByRole("button", { name: "Үүсгэх" }));

    await waitFor(() =>
      expect(screen.getByRole("alert")).toHaveTextContent("хамгийн багадаа 150 ₮"),
    );
    expect(screen.getByRole("button", { name: "Үүсгэх" })).toBeEnabled();
    expect(screen.getByRole("button", { name: /Буцах/ })).toBeEnabled();
  });

  // Regression (2026-10-22 audit): 30–30 in one aimag reached the backend and aimed a survey at a few people.
  it("explains a too narrow age range on the targeting step and keeps 'Дараах' off", async () => {
    vi.spyOn(platformSettingsApi, "get").mockResolvedValue(settings);
    render(<NewCampaignPage />);
    await userEvent.click(screen.getByRole("button", { name: /Судалгаа зөвхөн/ }));
    await userEvent.type(screen.getByLabelText("Судалгааны гарчиг"), "Хэрэглэгчийн судалгаа");
    await userEvent.click(next()); // → targeting
    expect(next()).toBeEnabled();

    const min = screen.getByLabelText("Хамгийн бага нас");
    const max = screen.getByLabelText("Хамгийн их нас");
    await userEvent.clear(min);
    await userEvent.type(min, "30");
    await userEvent.clear(max);
    await userEvent.type(max, "32");

    expect(screen.getByRole("alert")).toHaveTextContent(AGE_RANGE_TOO_NARROW_MESSAGE);
    expect(next()).toBeDisabled();

    await userEvent.clear(max);
    await userEvent.type(max, "35");
    expect(screen.queryByRole("alert")).not.toBeInTheDocument();
    expect(next()).toBeEnabled();
  });
});

describe("New campaign wizard — a quiz about the video", () => {
  /** Walks a video campaign to its survey step with a 30 s video picked. */
  async function toVideoSurveyStep() {
    render(<NewCampaignPage />);
    await userEvent.type(screen.getByLabelText("Судалгааны гарчиг"), "5G сурталчилгаа");
    await userEvent.click(next()); // → video
    const file = new File(["x"], "spot.mp4", { type: "video/mp4" });
    await userEvent.upload(document.getElementById("video-input") as HTMLInputElement, file);
    await waitFor(() => expect(next()).toBeEnabled());
    await userEvent.click(next()); // → targeting
    await userEvent.click(next()); // → budget
    await screen.findByLabelText(/Хүрэх үзэгчийн тоо/);
    await userEvent.click(next()); // → survey
  }

  async function chooseQuiz() {
    await userEvent.type(screen.getByLabelText("Асуулт 1"), "Видеонд ямар өнгийн утас гарсан бэ?");
    await userEvent.click(screen.getByRole("combobox", { name: "Хариултын төрөл" }));
    await userEvent.click(screen.getByRole("option", { name: /Зөв хариулттай/ }));
    await userEvent.type(screen.getByPlaceholderText("Хариулт 1"), "Улаан");
    await userEvent.type(screen.getByPlaceholderText("Хариулт 2"), "Цэнхэр");
  }

  it("sends the option marked correct with the quiz", async () => {
    vi.spyOn(platformSettingsApi, "get").mockResolvedValue(settings);
    const create = vi
      .spyOn(companyApi, "create")
      .mockResolvedValue(serverCampaign({ hasVideo: true, durationSeconds: 30 }));

    await toVideoSurveyStep();
    await chooseQuiz();
    await userEvent.click(screen.getByLabelText("Хариулт 2 зөв"));
    await userEvent.click(next()); // → review
    await userEvent.click(screen.getByRole("button", { name: "Үүсгэх" }));

    const body = create.mock.calls[0][0] as CreateCampaignBody;
    expect(body.questions).toEqual([
      {
        prompt: "Видеонд ямар өнгийн утас гарсан бэ?",
        type: "QUIZ",
        options: ["Улаан", "Цэнхэр"],
        required: true,
        correctAnswer: "Цэнхэр",
      },
    ]);
  });

  it("asks for the correct answer before creating", async () => {
    vi.spyOn(platformSettingsApi, "get").mockResolvedValue(settings);
    const create = vi.spyOn(companyApi, "create");

    await toVideoSurveyStep();
    await chooseQuiz();
    await userEvent.click(next()); // → review
    await userEvent.click(screen.getByRole("button", { name: "Үүсгэх" }));

    expect(await screen.findByRole("alert")).toHaveTextContent(
      "Асуулт 1: Зөв хариулттай асуултын зөв хариултыг сонгоно уу",
    );
    expect(create).not.toHaveBeenCalled();
  });

  it("does not offer a quiz to a survey without a video", async () => {
    vi.spyOn(platformSettingsApi, "get").mockResolvedValue(settings);
    await toBudgetStep();
    await screen.findByLabelText(/Хүрэх үзэгчийн тоо/);
    await userEvent.click(next()); // → survey
    await userEvent.click(screen.getByRole("combobox", { name: "Хариултын төрөл" }));
    expect(screen.queryByRole("option", { name: /Зөв хариулттай/ })).not.toBeInTheDocument();
  });
});

describe("New campaign wizard — voucher rewards", () => {
  const inTwoMonths = marketDay(60);

  async function describeVoucher() {
    await userEvent.type(screen.getByLabelText("Тасалбараар юу өгөх вэ"), "1 кофе үнэгүй");
    fireEvent.change(screen.getByLabelText("Хэдийг хүртэл хүчинтэй"), { target: { value: inTwoMonths } });
  }

  it("creates a voucher-only campaign with a count and no money at all", async () => {
    vi.spyOn(platformSettingsApi, "get").mockResolvedValue(settings);
    const create = vi.spyOn(companyApi, "create").mockResolvedValue(aVoucherCampaign({ status: "PENDING" }));
    await toBudgetStep();

    await userEvent.click(screen.getByRole("radio", { name: "Зөвхөн тасалбар" }));
    expect(screen.queryByLabelText(/Нийт төсөв/)).not.toBeInTheDocument();
    expect(next()).toBeDisabled();
    await describeVoucher();
    const count = screen.getByLabelText(/Хэдэн тасалбар/);
    await userEvent.clear(count);
    await userEvent.type(count, "200");
    await budgetToReview();
    expect(screen.getByText("Тасалбарын тоо").nextSibling).toHaveTextContent("200");
    expect(screen.queryByText("Төлөх дүн")).not.toBeInTheDocument();
    await userEvent.click(screen.getByRole("button", { name: "Үүсгэх" }));

    const body = create.mock.calls[0][0];
    expect(body).toMatchObject({
      rewardKind: "VOUCHER",
      targetViewers: 200,
      voucher: { title: "1 кофе үнэгүй", terms: "", validUntil: inTwoMonths },
    });
    expect(body).not.toHaveProperty("totalBudget");
    expect(body).not.toHaveProperty("rewardPerUser");
    expect(await screen.findByText("Нийт дүн: 200 тасалбар")).toBeInTheDocument();
  });

  it("sends the budget and the voucher together when both are given", async () => {
    vi.spyOn(platformSettingsApi, "get").mockResolvedValue(settings);
    const create = vi.spyOn(companyApi, "create").mockResolvedValue(serverCampaign());
    await toBudgetStep();

    await userEvent.click(screen.getByRole("radio", { name: "Мөнгө + тасалбар" }));
    await screen.findByLabelText(/Нийт төсөв/);
    expect(next()).toBeDisabled();
    await describeVoucher();
    await budgetToReview();
    await userEvent.click(screen.getByRole("button", { name: "Үүсгэх" }));

    expect(create.mock.calls[0][0]).toMatchObject({
      rewardKind: "MONEY_AND_VOUCHER",
      totalBudget: 1_000_000,
      targetViewers: 1_000,
      voucher: { title: "1 кофе үнэгүй" },
    });
  });

  it("needs no commission settings for a voucher-only campaign", async () => {
    vi.spyOn(platformSettingsApi, "get").mockRejectedValue(new Error("x"));
    await toBudgetStep();

    await userEvent.click(screen.getByRole("radio", { name: "Зөвхөн тасалбар" }));
    await describeVoucher();

    expect(next()).toBeEnabled();
  });
});
