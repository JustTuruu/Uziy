package mn.uziy.backend.voucher;

import java.security.SecureRandom;
import java.util.Locale;
import org.springframework.stereotype.Component;

/** Random (never sequential) numbers, so one voucher tells nothing about the next. */
@Component
class VoucherCodeGenerator {

    private static final int BOUND = 100_000_000;

    private final SecureRandom random = new SecureRandom();

    String next() {
        return String.format(Locale.ROOT, "%0" + VoucherCode.DIGITS + "d", random.nextInt(BOUND));
    }
}
