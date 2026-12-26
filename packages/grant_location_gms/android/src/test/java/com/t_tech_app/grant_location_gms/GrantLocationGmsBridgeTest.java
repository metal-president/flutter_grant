package com.t_tech_app.grant_location_gms;

import static org.junit.Assert.assertEquals;
import static org.junit.Assert.assertFalse;
import static org.junit.Assert.assertTrue;

import android.app.Activity;
import android.app.PendingIntent;
import android.content.Intent;
import android.content.IntentSender;
import android.os.Bundle;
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
import org.robolectric.android.controller.ActivityController;
import org.robolectric.annotation.Config;
import org.robolectric.shadows.ShadowLooper;

@RunWith(RobolectricTestRunner.class)
@Config(sdk = 34)
public class GrantLocationGmsBridgeTest {
  /** Counts the dialogs it showed. */
  public static class TestActivity extends Activity {
    int dialogs;

    @Override
    public void startIntentSenderForResult(
        IntentSender intent,
        int requestCode,
        Intent fillInIntent,
        int flagsMask,
        int flagsValues,
        int extraFlags,
        Bundle options)
        throws IntentSender.SendIntentException {
      dialogs++;
      super.startIntentSenderForResult(
          intent, requestCode, fillInIntent, flagsMask, flagsValues, extraFlags, options);
    }
  }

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
    TestActivity below = newActivity();
    attachEngine(below);
    attachEngine(newActivity()).onDetachedFromActivity();
    openDialog();
    assertEquals(1, below.dialogs);
    answer(Activity.RESULT_OK);
    assertEquals(List.of("on"), results);
  }

  @Test
  public void theActivityWithTheFocusShowsTheDialogWhenTwoAreSideBySide() {
    ActivityController<TestActivity> controller =
        Robolectric.buildActivity(TestActivity.class).setup();
    TestActivity front = controller.get();
    attachEngine(front);
    controller.pause().resume();
    attachEngine(newActivity());
    controller.windowFocusChanged(true);
    openDialog();
    assertEquals(1, front.dialogs);
    answer(Activity.RESULT_OK);
    assertEquals(List.of("on"), results);
  }

  @Test
  public void theActivityThatCameToTheFrontShowsTheDialogBeforeItHasTheFocus() {
    ActivityController<TestActivity> controller =
        Robolectric.buildActivity(TestActivity.class).setup();
    attachEngine(controller.get());
    controller.pause();
    ActivityController<TestActivity> behind =
        Robolectric.buildActivity(TestActivity.class).setup().windowFocusChanged(true);
    attachEngine(behind.get());
    // The app brings the activity that it opened first back to the front.
    behind.pause();
    controller.resume();
    openDialog();
    assertEquals(1, controller.get().dialogs);
    assertEquals(0, behind.get().dialogs);
  }

  @Test
  public void anActivityRecreatedBehindDoesNotShowTheDialog() {
    TestActivity front = newActivity();
    attachEngine(front);
    ActivityController<TestActivity> behind = Robolectric.buildActivity(TestActivity.class);
    attachEngine(behind.get());
    // Android resumes it and pauses it at once.
    behind.setup().pause();
    openDialog();
    assertEquals(1, front.dialogs);
    assertEquals(0, behind.get().dialogs);
  }

  @Test
  public void theActivityThatWasInFrontLastShowsTheDialogWhileAnotherAppIsInFront() {
    ActivityController<TestActivity> controller =
        Robolectric.buildActivity(TestActivity.class).setup();
    attachEngine(controller.get());
    controller.pause();
    ActivityController<TestActivity> behind =
        Robolectric.buildActivity(TestActivity.class).setup();
    attachEngine(behind.get());
    behind.pause();
    controller.resume().pause();
    openDialog();
    assertEquals(1, controller.get().dialogs);
  }

  @Test
  public void theActivityBelowShowsTheDialogWhileTheOneOnTopCloses() {
    TestActivity below = newActivity();
    attachEngine(below);
    Activity closing = newActivity();
    GrantLocationGmsPlugin top = attachEngine(closing);
    GrantLocationGmsBridge.Request request = GrantLocationGmsBridge.begin(results::add);
    closing.finish();
    GrantLocationGmsBridge.resolve(request, needsDialog());
    assertEquals(1, below.dialogs);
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
    TestActivity below = newActivity();
    attachEngine(below);
    GrantLocationGmsPlugin top = attachEngine(newActivity());
    GrantLocationGmsBridge.Request request = GrantLocationGmsBridge.begin(results::add);
    top.onDetachedFromActivity();
    assertEquals(List.of("notshown"), results);
    // The answer of the check comes too late, also for the next request.
    GrantLocationGmsBridge.begin(results::add);
    GrantLocationGmsBridge.resolve(request, needsDialog());
    assertEquals(0, below.dialogs);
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

  private static TestActivity newActivity() {
    return Robolectric.buildActivity(TestActivity.class).setup().get();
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
