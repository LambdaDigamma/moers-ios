package android.database;

/**
 * The framework's SQLException for the JVM unit tests, which keeps its message.
 *
 * <p>On Android, androidx.sqlite reports errors of every driver, the bundled one included, as this
 * class, and Room's {@code @Upsert} reads the message to tell a uniqueness conflict (update the
 * row) from other errors. The stub in the unit tests' android.jar drops the message, so every
 * upsert of an existing row would fail. This class comes first on the test classpath and is
 * never part of the app.
 */
public class SQLException extends RuntimeException {

    public SQLException() {
        super();
    }

    public SQLException(String error) {
        super(error);
    }

    public SQLException(String error, Throwable cause) {
        super(error, cause);
    }
}
