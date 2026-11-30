package com.t_tech_app.grant_health;

import static org.junit.Assert.assertFalse;
import static org.junit.Assert.assertTrue;
import static org.robolectric.Shadows.shadowOf;

import android.app.Application;
import android.content.pm.PackageInfo;
import org.junit.Test;
import org.junit.runner.RunWith;
import org.robolectric.RobolectricTestRunner;
import org.robolectric.RuntimeEnvironment;
import org.robolectric.annotation.Config;

@RunWith(RobolectricTestRunner.class)
@Config(sdk = 34)
public class GrantHealthBridgeTest {
  @Test
  @Config(sdk = 34)
  public void healthConnectIsPartOfAndroid14() {
    GrantHealthBridge.context = null;
    assertTrue(GrantHealthBridge.healthConnectAvailable());
  }

  @Test
  @Config(sdk = 33)
  public void earlierVersionsNeedTheApp() {
    Application app = RuntimeEnvironment.getApplication();
    GrantHealthBridge.context = app;
    assertFalse(GrantHealthBridge.healthConnectAvailable());
    PackageInfo info = new PackageInfo();
    info.packageName = "com.google.android.apps.healthdata";
    shadowOf(app.getPackageManager()).installPackage(info);
    assertTrue(GrantHealthBridge.healthConnectAvailable());
  }
}
