package com.t_tech_app.grant_bluetooth;

import android.bluetooth.BluetoothAdapter;
import android.bluetooth.BluetoothManager;
import android.content.Context;
import androidx.annotation.Keep;
import androidx.annotation.Nullable;

/** Bluetooth adapter state. Called from Dart through JNIgen bindings. */
@Keep
public final class GrantBluetoothBridge {
  private GrantBluetoothBridge() {}

  @Nullable static Context context;

  /** 0 on, 1 off, 2 no Bluetooth on the device, 3 unknown (not allowed to read it). */
  public static int serviceStatus() {
    Context c = context;
    if (c == null) return 3;
    BluetoothManager manager = c.getSystemService(BluetoothManager.class);
    BluetoothAdapter adapter = manager == null ? null : manager.getAdapter();
    if (adapter == null) return 2;
    try {
      return adapter.isEnabled() ? 0 : 1;
    } catch (SecurityException e) {
      return 3;
    }
  }
}
