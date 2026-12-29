package mn.uziy.backend.domain;

/** What a viewer receives for completing a campaign (owner, 2026-12-26). */
public enum RewardKind {
    MONEY(true, false),
    MONEY_AND_VOUCHER(true, true),
    VOUCHER(false, true);

    private final boolean paysMoney;
    private final boolean givesVoucher;

    RewardKind(boolean paysMoney, boolean givesVoucher) {
        this.paysMoney = paysMoney;
        this.givesVoucher = givesVoucher;
    }

    public boolean paysMoney() {
        return paysMoney;
    }

    public boolean givesVoucher() {
        return givesVoucher;
    }
}
