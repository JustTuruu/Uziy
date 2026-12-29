package mn.uziy.backend.voucher;

import static org.assertj.core.api.Assertions.assertThat;

import java.util.stream.IntStream;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.params.ParameterizedTest;
import org.junit.jupiter.params.provider.ValueSource;

class VoucherCodeTest {

    @ParameterizedTest
    @ValueSource(strings = {"48271935", "UZ 4827 1935", "uz48271935", " 4827-1935 ", "UZ-4827-1935"})
    void acceptsTheNumberHoweverItIsTyped(String typed) {
        assertThat(VoucherCode.parse(typed)).contains("48271935");
    }

    @ParameterizedTest
    @ValueSource(strings = {"", "UZ", "4827193", "482719355", "4827193a", "' OR 1=1 --", "４８２７１９３５"})
    void refusesEverythingElse(String typed) {
        assertThat(VoucherCode.parse(typed)).isEmpty();
    }

    @Test
    void generatedNumbersAreAlwaysValid() {
        VoucherCodeGenerator codes = new VoucherCodeGenerator();
        assertThat(IntStream.range(0, 1_000).mapToObj(i -> codes.next()))
                .allMatch(c -> VoucherCode.parse(c).equals(java.util.Optional.of(c)));
    }
}
