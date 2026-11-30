package com.t_tech_app.grant_location_gms;

import static org.junit.Assert.assertEquals;
import static org.junit.Assert.assertFalse;

import android.app.Activity;
import java.util.ArrayList;
import java.util.List;
import org.junit.After;
import org.junit.Test;
import org.junit.runner.RunWith;
import org.robolectric.Robolectric;
import org.robolectric.RobolectricTestRunner;
import org.robolectric.RuntimeEnvironment;
import org.robolectric.annotation.Config;
import org.robolectric.shadows.ShadowLooper;

@RunWith(RobolectricTestRunner.class)
@Config(sdk = 34)
public class GrantLocationGmsBridgeTest {
  private final List<String> results = new ArrayList<>();

  @After
  public void tearDown() {
    GrantLocationGmsBridge.context = null;
    GrantLocationGmsBridge.activity = null;
  }

  @Test
  public void withoutActivityNothingIsShown() {
    GrantLocationGmsBridge.context = RuntimeEnvironment.getApplication();
    GrantLocationGmsBridge.requestEnable(false, results::add);
    ShadowLooper.idleMainLooper();
    assertEquals(List.of("notshown"), results);
  }

  @Test
  public void everyCallGetsAResult() {
    GrantLocationGmsBridge.context = RuntimeEnvironment.getApplication();
    GrantLocationGmsBridge.activity = Robolectric.buildActivity(Activity.class).setup().get();
    // Both calls are queued before the main looper runs them.
    GrantLocationGmsBridge.requestEnable(false, results::add);
    GrantLocationGmsBridge.requestEnable(false, results::add);
    ShadowLooper.idleMainLooper();
    assertEquals(List.of("unavailable", "unavailable"), results);
  }

  @Test
  public void withoutPlayServicesItIsUnavailable() {
    GrantLocationGmsBridge.context = RuntimeEnvironment.getApplication();
    GrantLocationGmsBridge.activity = Robolectric.buildActivity(Activity.class).setup().get();
    GrantLocationGmsBridge.requestEnable(false, results::add);
    ShadowLooper.idleMainLooper();
    assertEquals(List.of("unavailable"), results);
  }

  @Test
  public void finishWithoutRequestDoesNothing() {
    GrantLocationGmsBridge.finish("off");
    assertEquals(List.of(), results);
  }

  @Test
  public void otherActivityResultsAreIgnored() {
    assertFalse(GrantLocationGmsBridge.RESULTS.onActivityResult(1, Activity.RESULT_OK, null));
  }
}
