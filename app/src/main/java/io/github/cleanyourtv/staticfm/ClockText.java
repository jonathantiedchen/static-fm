package io.github.cleanyourtv.staticfm;

/** The time on the clock card: always two digits of hours and two of minutes, so the card keeps its width. */
final class ClockText {
    private ClockText() {}

    /** Whether to count 24 hours: the installer's choice, "12" or "24", else what the TV's own settings say. */
    static boolean is24(String format, boolean system) {
        return "24".equals(format) || (!"12".equals(format) && system);
    }

    static String of(int hourOfDay, int minute, boolean is24) {
        int hour = is24 ? hourOfDay : (hourOfDay + 11) % 12 + 1;
        return two(hour) + ":" + two(minute);
    }

    private static String two(int n) {
        return n < 10 ? "0" + n : Integer.toString(n);
    }
}
