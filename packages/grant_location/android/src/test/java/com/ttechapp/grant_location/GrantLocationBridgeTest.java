package com.ttechapp.grant_location;

import static org.junit.Assert.assertFalse;
import static org.junit.Assert.assertTrue;
import static org.robolectric.Shadows.shadowOf;

import android.app.Application;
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
  @Test
  @Config(sdk = 34)
  public void readsLocationServices() {
    Application app = RuntimeEnvironment.getApplication();
    GrantLocationBridge.context = app;
    shadowOf(app.getSystemService(LocationManager.class)).setLocationEnabled(false);
    assertFalse(GrantLocationBridge.serviceEnabled());
    shadowOf(app.getSystemService(LocationManager.class)).setLocationEnabled(true);
    assertTrue(GrantLocationBridge.serviceEnabled());
  }

  @Test
  @Config(sdk = 27)
  @SuppressWarnings("deprecation")
  public void readsTheLocationModeBeforeAndroid9() {
    Application app = RuntimeEnvironment.getApplication();
    GrantLocationBridge.context = app;
    Settings.Secure.putInt(
        app.getContentResolver(), Settings.Secure.LOCATION_MODE, Settings.Secure.LOCATION_MODE_OFF);
    assertFalse(GrantLocationBridge.serviceEnabled());
    Settings.Secure.putInt(
        app.getContentResolver(),
        Settings.Secure.LOCATION_MODE,
        Settings.Secure.LOCATION_MODE_HIGH_ACCURACY);
    assertTrue(GrantLocationBridge.serviceEnabled());
  }

  @Test
  public void withoutContextItIsOff() {
    GrantLocationBridge.context = null;
    assertFalse(GrantLocationBridge.serviceEnabled());
  }
}
