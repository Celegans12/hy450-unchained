package android.os;

/** Compile-time stub of the @SystemApi android.os.UpdateEngineCallback. Not packaged. */
public abstract class UpdateEngineCallback {
    public abstract void onStatusUpdate(int status, float percent);
    public abstract void onPayloadApplicationComplete(int errorCode);
}
