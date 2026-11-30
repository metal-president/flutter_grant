package com.t_tech_app.grant_location;

import static org.junit.Assert.assertEquals;
import static org.robolectric.Shadows.shadowOf;

import android.app.Application;
import android.content.pm.PackageManager;
import android.location.LocationManager;
import android.provider.Settings;
import org.junit.Test;
import org.junit.runner.RunWith;
import org.robolectric.RobolectricTestRunner;
import org.robolectric.RuntimeEnvironment;
import org.robolectric.annotation.Config;

@RunWith(RobolectricTestRunner.class)
@Config(sdk = 34)
public class GrantLocationBridgeTest {
  private Application app() {
    Application app = RuntimeEnvironment.getApplication();
    shadowOf(app.getPackageManager()).setSystemFeature(PackageManager.FEATURE_LOCATION, true);
    GrantLocationBridge.context = app;
    return app;
  }

  @Test
  public void readsLocationServices() {
    Application app = app();
    shadowOf(app.getSystemService(LocationManager.class)).setLocationEnabled(false);
    assertEquals(1, GrantLocationBridge.serviceStatus());
    shadowOf(app.getSystemService(LocationManager.class)).setLocationEnabled(true);
    assertEquals(0, GrantLocationBridge.serviceStatus());
  }

  @Test
  @Config(sdk = 27)
  @SuppressWarnings("deprecation")
  public void readsTheLocationModeBeforeAndroid9() {
    Application app = app();
    Settings.Secure.putInt(
        app.getContentResolver(), Settings.Secure.LOCATION_MODE, Settings.Secure.LOCATION_MODE_OFF);
    assertEquals(1, GrantLocationBridge.serviceStatus());
    Settings.Secure.putInt(
        app.getContentResolver(),
        Settings.Secure.LOCATION_MODE,
        Settings.Secure.LOCATION_MODE_HIGH_ACCURACY);
    assertEquals(0, GrantLocationBridge.serviceStatus());
  }

  @Test
  public void withoutLocationHardwareItIsNotAvailable() {
    Application app = app();
    shadowOf(app.getPackageManager()).setSystemFeature(PackageManager.FEATURE_LOCATION, false);
    assertEquals(2, GrantLocationBridge.serviceStatus());
  }

  @Test
  public void withoutContextItIsUnknown() {
    GrantLocationBridge.context = null;
    assertEquals(3, GrantLocationBridge.serviceStatus());
  }
}
