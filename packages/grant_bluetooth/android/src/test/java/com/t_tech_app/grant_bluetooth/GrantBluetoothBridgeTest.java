package com.t_tech_app.grant_bluetooth;

import static org.junit.Assert.assertEquals;
import static org.robolectric.Shadows.shadowOf;

import android.bluetooth.BluetoothAdapter;
import org.junit.Test;
import org.junit.runner.RunWith;
import org.robolectric.RobolectricTestRunner;
import org.robolectric.RuntimeEnvironment;
import org.robolectric.annotation.Config;

@RunWith(RobolectricTestRunner.class)
@Config(sdk = 34)
public class GrantBluetoothBridgeTest {
  @Test
  @SuppressWarnings("deprecation")
  public void readsTheAdapter() {
    GrantBluetoothBridge.context = RuntimeEnvironment.getApplication();
    BluetoothAdapter adapter = BluetoothAdapter.getDefaultAdapter();
    shadowOf(adapter).setEnabled(true);
    assertEquals(0, GrantBluetoothBridge.serviceStatus());
    shadowOf(adapter).setEnabled(false);
    assertEquals(1, GrantBluetoothBridge.serviceStatus());
  }

  @Test
  public void withoutContextItIsUnknown() {
    GrantBluetoothBridge.context = null;
    assertEquals(3, GrantBluetoothBridge.serviceStatus());
  }
}
