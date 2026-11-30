package com.t_tech_app.grant_nearby_wifi;

import android.net.wifi.WifiManager;
import android.content.Context;
import androidx.annotation.Keep;
import androidx.annotation.Nullable;

/** Wi-Fi state. Called from Dart through JNIgen bindings. */
@Keep
public final class GrantNearbyWifiBridge {
  private GrantNearbyWifiBridge() {}

  @Nullable static Context context;

  /** 0 Wi-Fi on, 1 off, 2 no Wi-Fi on the device, 3 unknown. */
  public static int serviceStatus() {
    Context c = context;
    if (c == null) return 3;
    WifiManager manager = c.getSystemService(WifiManager.class);
    if (manager == null) return 2;
    try {
      return manager.isWifiEnabled() ? 0 : 1;
    } catch (SecurityException e) {
      return 3;
    }
  }
}
