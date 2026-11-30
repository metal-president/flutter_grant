package com.t_tech_app.grant_location;

import android.content.Context;
import android.content.pm.PackageManager;
import android.location.LocationManager;
import android.os.Build;
import android.provider.Settings;
import androidx.annotation.Keep;
import androidx.annotation.Nullable;

/** Location services state. Called from Dart through JNIgen bindings. */
@Keep
public final class GrantLocationBridge {
  private GrantLocationBridge() {}

  @Nullable static Context context;

  /** 0 location services on, 1 off, 2 the device has no location hardware, 3 unknown. */
  @SuppressWarnings("deprecation") // LOCATION_MODE, read only below Android 9.
  public static int serviceStatus() {
    Context c = context;
    if (c == null) return 3;
    if (!c.getPackageManager().hasSystemFeature(PackageManager.FEATURE_LOCATION)) return 2;
    boolean on;
    if (Build.VERSION.SDK_INT >= 28) {
      LocationManager manager = c.getSystemService(LocationManager.class);
      on = manager != null && manager.isLocationEnabled();
    } else {
      on =
          Settings.Secure.getInt(
                  c.getContentResolver(),
                  Settings.Secure.LOCATION_MODE,
                  Settings.Secure.LOCATION_MODE_OFF)
              != Settings.Secure.LOCATION_MODE_OFF;
    }
    return on ? 0 : 1;
  }
}
