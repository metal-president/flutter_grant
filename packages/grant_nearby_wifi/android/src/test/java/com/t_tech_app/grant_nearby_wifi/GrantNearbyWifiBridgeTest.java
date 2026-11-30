package com.t_tech_app.grant_nearby_wifi;

import static org.junit.Assert.assertEquals;
import static org.robolectric.Shadows.shadowOf;

import android.app.Application;
import android.net.wifi.WifiManager;
import org.junit.Test;
import org.junit.runner.RunWith;
import org.robolectric.RobolectricTestRunner;
import org.robolectric.RuntimeEnvironment;
import org.robolectric.annotation.Config;

@RunWith(RobolectricTestRunner.class)
@Config(sdk = 34)
public class GrantNearbyWifiBridgeTest {
  @Test
  @SuppressWarnings("deprecation")
  public void readsWifi() {
    Application app = RuntimeEnvironment.getApplication();
    GrantNearbyWifiBridge.context = app;
    WifiManager wifi = app.getSystemService(WifiManager.class);
    wifi.setWifiEnabled(true);
    assertEquals(0, GrantNearbyWifiBridge.serviceStatus());
    wifi.setWifiEnabled(false);
    assertEquals(1, GrantNearbyWifiBridge.serviceStatus());
  }

  @Test
  public void withoutContextItIsUnknown() {
    GrantNearbyWifiBridge.context = null;
    assertEquals(3, GrantNearbyWifiBridge.serviceStatus());
  }
}
