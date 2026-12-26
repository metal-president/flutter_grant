package com.t_tech_app.grant_location_gms;

import static org.junit.Assert.assertEquals;
import static org.junit.Assert.assertFalse;
import static org.junit.Assert.assertNotNull;
import static org.junit.Assert.assertNull;
import static org.junit.Assert.assertTrue;
import static org.robolectric.Shadows.shadowOf;

import android.app.Activity;
import android.app.PendingIntent;
import android.content.Intent;
import com.google.android.gms.common.api.ApiException;
import com.google.android.gms.common.api.ResolvableApiException;
import com.google.android.gms.common.api.Status;
import com.google.android.gms.location.LocationSettingsStatusCodes;
import io.flutter.embedding.engine.plugins.activity.ActivityPluginBinding;
import java.lang.reflect.Proxy;
import java.util.ArrayList;
import java.util.List;
import org.junit.After;
import org.junit.Before;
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
  private final List<GrantLocationGmsPlugin> engines = new ArrayList<>();
  private final List<String> results = new ArrayList<>();

  @Before
  public void setUp() {
    GrantLocationGmsBridge.context = RuntimeEnvironment.getApplication();
  }

  @After
  public void tearDown() {
    for (GrantLocationGmsPlugin plugin : engines) plugin.onDetachedFromActivity();
    GrantLocationGmsBridge.context = null;
  }

  @Test
  public void withoutActivityNothingIsShown() {
    GrantLocationGmsBridge.requestEnable(false, results::add);
    ShadowLooper.idleMainLooper();
    assertEquals(List.of("notshown"), results);
  }

  @Test
  public void everyCallGetsAResult() {
    attachEngine(newActivity());
    // Both calls are queued before the main looper runs them.
    GrantLocationGmsBridge.requestEnable(false, results::add);
    GrantLocationGmsBridge.requestEnable(false, results::add);
    ShadowLooper.idleMainLooper();
    assertEquals(List.of("unavailable", "unavailable"), results);
  }

  @Test
  public void withoutPlayServicesItIsUnavailable() {
    attachEngine(newActivity());
    GrantLocationGmsBridge.requestEnable(false, results::add);
    ShadowLooper.idleMainLooper();
    assertEquals(List.of("unavailable"), results);
  }

  @Test
  public void aCallWhileTheDialogIsOpenGetsItsResult() {
    attachEngine(newActivity());
    openDialog();
    GrantLocationGmsBridge.requestEnable(true, results::add);
    ShadowLooper.idleMainLooper();
    assertEquals(List.of(), results);
    answer(Activity.RESULT_OK);
    assertEquals(List.of("on", "on"), results);
    // The dialog can open again.
    openDialog();
    answer(Activity.RESULT_CANCELED);
    assertEquals(List.of("on", "on", "off"), results);
  }

  @Test
  public void aFailureWithoutDialogEndsTheRequest() {
    attachEngine(newActivity());
    GrantLocationGmsBridge.resolve(
        GrantLocationGmsBridge.begin(results::add),
        new ApiException(new Status(LocationSettingsStatusCodes.SETTINGS_CHANGE_UNAVAILABLE)));
    GrantLocationGmsBridge.resolve(
        GrantLocationGmsBridge.begin(results::add), new IllegalStateException("boom"));
    assertEquals(2, results.size());
    assertEquals("cannot", results.get(0));
    assertTrue(results.get(1).startsWith("e:"));
  }

  @Test
  public void theActivityBelowShowsTheDialogOnceTheOneOnTopIsGone() {
    Activity below = newActivity();
    attachEngine(below);
    attachEngine(newActivity()).onDetachedFromActivity();
    openDialog();
    assertNotNull(shadowOf(below).getNextStartedActivityForResult());
    answer(Activity.RESULT_OK);
    assertEquals(List.of("on"), results);
  }

  @Test
  public void theActivityBelowShowsTheDialogWhileTheOneOnTopCloses() {
    Activity below = newActivity();
    attachEngine(below);
    Activity closing = newActivity();
    GrantLocationGmsPlugin top = attachEngine(closing);
    GrantLocationGmsBridge.Request request = GrantLocationGmsBridge.begin(results::add);
    closing.finish();
    GrantLocationGmsBridge.resolve(request, needsDialog());
    assertNotNull(shadowOf(below).getNextStartedActivityForResult());
    // Android destroys the closing activity later. The dialog is not its own.
    top.onDetachedFromActivity();
    assertEquals(List.of(), results);
    answer(Activity.RESULT_OK);
    assertEquals(List.of("on"), results);
  }

  @Test
  public void anEngineWithoutActivityEndsNothing() {
    attachEngine(newActivity());
    openDialog();
    new GrantLocationGmsPlugin().onDetachedFromEngine(null);
    assertEquals(List.of(), results);
    answer(Activity.RESULT_CANCELED);
    assertEquals(List.of("off"), results);
  }

  @Test
  public void theActivityGoingAwayEndsTheRequest() {
    Activity below = newActivity();
    attachEngine(below);
    GrantLocationGmsPlugin top = attachEngine(newActivity());
    GrantLocationGmsBridge.Request request = GrantLocationGmsBridge.begin(results::add);
    top.onDetachedFromActivity();
    assertEquals(List.of("notshown"), results);
    // The answer of the check comes too late, also for the next request.
    GrantLocationGmsBridge.begin(results::add);
    GrantLocationGmsBridge.resolve(request, needsDialog());
    assertNull(shadowOf(below).getNextStartedActivityForResult());
    assertEquals(List.of("notshown"), results);
  }

  @Test
  public void anActivityStaysWhileOneOfItsEnginesIsAttached() {
    Activity activity = newActivity();
    GrantLocationGmsPlugin first = attachEngine(activity);
    GrantLocationGmsPlugin second = attachEngine(activity);
    openDialog();
    first.onDetachedFromActivity();
    assertEquals(List.of(), results);
    second.onDetachedFromActivity();
    assertEquals(List.of("notshown"), results);
  }

  @Test
  public void aRecreatedActivityGetsTheResult() {
    GrantLocationGmsPlugin engine = attachEngine(newActivity());
    openDialog();
    engine.onDetachedFromActivityForConfigChanges();
    engine.onReattachedToActivityForConfigChanges(binding(newActivity()));
    assertEquals(List.of(), results);
    answer(Activity.RESULT_OK);
    assertEquals(List.of("on"), results);
  }

  @Test
  public void aRecreatedActivityGoingAwayEndsTheRequest() {
    GrantLocationGmsPlugin engine = attachEngine(newActivity());
    openDialog();
    // An engine that is not kept ends with the old activity, and the new
    // activity starts another one.
    engine.onDetachedFromActivityForConfigChanges();
    engine.onDetachedFromEngine(null);
    GrantLocationGmsPlugin next = attachEngine(newActivity());
    assertEquals(List.of(), results);
    next.onDetachedFromActivity();
    assertEquals(List.of("notshown"), results);
  }

  @Test
  public void otherActivityResultsAreIgnored() {
    assertFalse(GrantLocationGmsBridge.RESULTS.onActivityResult(1, Activity.RESULT_OK, null));
    // One that comes after the request ended does nothing.
    answer(Activity.RESULT_OK);
    assertEquals(List.of(), results);
  }

  private static Activity newActivity() {
    return Robolectric.buildActivity(Activity.class).setup().get();
  }

  /** The plugin of a new engine, which attaches to {@code activity}. */
  private GrantLocationGmsPlugin attachEngine(Activity activity) {
    GrantLocationGmsPlugin plugin = new GrantLocationGmsPlugin();
    plugin.onAttachedToActivity(binding(activity));
    engines.add(plugin);
    return plugin;
  }

  private static ActivityPluginBinding binding(Activity activity) {
    return (ActivityPluginBinding)
        Proxy.newProxyInstance(
            GrantLocationGmsBridgeTest.class.getClassLoader(),
            new Class<?>[] {ActivityPluginBinding.class},
            (proxy, method, args) -> method.getName().equals("getActivity") ? activity : null);
  }

  /** Starts a request whose check finds that the dialog is needed. */
  private void openDialog() {
    GrantLocationGmsBridge.resolve(GrantLocationGmsBridge.begin(results::add), needsDialog());
  }

  private static ResolvableApiException needsDialog() {
    PendingIntent dialog =
        PendingIntent.getActivity(
            RuntimeEnvironment.getApplication(),
            0,
            new Intent("dialog"),
            PendingIntent.FLAG_IMMUTABLE);
    return new ResolvableApiException(
        new Status(LocationSettingsStatusCodes.RESOLUTION_REQUIRED, "", dialog));
  }

  private static void answer(int resultCode) {
    assertTrue(
        GrantLocationGmsBridge.RESULTS.onActivityResult(
            GrantLocationGmsBridge.REQUEST_CODE, resultCode, null));
  }
}
