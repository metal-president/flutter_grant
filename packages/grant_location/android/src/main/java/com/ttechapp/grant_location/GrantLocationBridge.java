package com.ttechapp.grant_location;

import android.location.LocationManager;
import android.os.Build;
import android.provider.Settings;
import android.content.Context;
import androidx.annotation.Keep;
import androidx.annotation.Nullable;

/** Location services state. Called from Dart through JNIgen bindings. */
@Keep
public final class GrantLocationBridge {
  private GrantLocationBridge() {}

  @Nullable static Context context;

  /** Whether location services are on. */
  @SuppressWarnings("deprecation") // LOCATION_MODE, read only below Android 9.
  public static boolean serviceEnabled() {
    Context c = context;
    if (c == null) return false;
    if (Build.VERSION.SDK_INT >= 28) {
      LocationManager manager = c.getSystemService(LocationManager.class);
      return manager != null && manager.isLocationEnabled();
    }
    return Settings.Secure.getInt(
            c.getContentResolver(), Settings.Secure.LOCATION_MODE, Settings.Secure.LOCATION_MODE_OFF)
        != Settings.Secure.LOCATION_MODE_OFF;
  }
}
