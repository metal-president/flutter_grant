package com.t_tech_app.grant_all_files;

import android.os.Build;
import android.os.Environment;
import android.content.Context;
import androidx.annotation.Keep;
import androidx.annotation.Nullable;

/** All files access. Called from Dart through JNIgen bindings. */
@Keep
public final class GrantAllFilesBridge {
  private GrantAllFilesBridge() {}

  @Nullable static Context context;

  /** Whether the app can manage all files. Android 11 and later only. */
  public static boolean granted() {
    return Build.VERSION.SDK_INT >= 30 && Environment.isExternalStorageManager();
  }
}
