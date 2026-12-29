package mn.uziy.backend.voucher;

import java.util.Optional;
import java.util.regex.Pattern;

/** The number on a voucher: eight digits, printed as "UZ 1234 5678". */
final class VoucherCode {

    static final int DIGITS = 8;
    private static final Pattern STORED = Pattern.compile("[0-9]{" + DIGITS + "}");
    private static final Pattern DECORATION = Pattern.compile("^UZ|[\\s-]");

    private VoucherCode() {
    }

    /** What the company typed or scanned, as stored; empty when it cannot be a voucher number. */
    static Optional<String> parse(String typed) {
        String digits = DECORATION.matcher(typed.strip().toUpperCase(java.util.Locale.ROOT)).replaceAll("");
        return STORED.matcher(digits).matches() ? Optional.of(digits) : Optional.empty();
    }
}
