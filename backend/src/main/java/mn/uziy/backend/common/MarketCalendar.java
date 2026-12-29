package mn.uziy.backend.common;

import java.time.Clock;
import java.time.LocalDate;
import java.time.ZoneId;

/** The market's calendar: 23:30 in Ulaanbaatar belongs to that day, not to the UTC one. */
public final class MarketCalendar {

    public static final ZoneId ZONE = ZoneId.of("Asia/Ulaanbaatar");

    private MarketCalendar() {
    }

    public static LocalDate today(Clock clock) {
        return LocalDate.now(clock.withZone(ZONE));
    }
}
