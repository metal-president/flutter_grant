package com.t_tech_app.grant;

import static org.junit.Assert.assertEquals;
import static org.junit.Assert.assertFalse;
import static org.junit.Assert.assertNull;
import static org.junit.Assert.assertTrue;
import static org.robolectric.Shadows.shadowOf;

import android.app.Activity;
import android.app.Application;
import android.content.Intent;
import android.content.pm.PackageManager;
import android.os.Bundle;
import android.os.Handler;
import android.os.Looper;
import android.provider.Settings;
import io.flutter.embedding.engine.plugins.activity.ActivityPluginBinding;
import org.robolectric.RuntimeEnvironment;
import java.io.File;
import java.lang.reflect.Proxy;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.util.ArrayList;
import java.util.List;
import java.util.concurrent.TimeUnit;
import org.junit.After;
import org.junit.Before;
import org.junit.Test;
import org.junit.runner.RunWith;
import org.robolectric.Robolectric;
import org.robolectric.RobolectricTestRunner;
import org.robolectric.android.controller.ActivityController;
import org.robolectric.annotation.Config;
import org.robolectric.shadows.ShadowLooper;

@RunWith(RobolectricTestRunner.class)
@Config(sdk = 34)
public class GrantBridgeTest {
  private static final String CAMERA = "android.permission.CAMERA";
  private static final String MIC = "android.permission.RECORD_AUDIO";
  private static final String ENABLE = "android.bluetooth.adapter.action.REQUEST_ENABLE";
  private static final String FINE = "android.permission.ACCESS_FINE_LOCATION";
  private static final String COARSE = "android.permission.ACCESS_COARSE_LOCATION";

  /** Keeps what it started for a result: Robolectric has one list for all. */
  public static class TestActivity extends Activity {
    final List<String> started = new ArrayList<>();

    @Override
    public void startActivityForResult(Intent intent, int requestCode, Bundle options) {
      started.add(intent.getAction());
      super.startActivityForResult(intent, requestCode, options);
    }
  }

  private Application app;
  private ActivityController<TestActivity> controller;
  private TestActivity activity;
  /** The plugin of the engine attached to {@link #activity}. */
  private GrantPlugin engine;
  private final List<GrantPlugin> engines = new ArrayList<>();
  private final List<String> results = new ArrayList<>();

  @Before
  public void setUp() {
    app = RuntimeEnvironment.getApplication();
    controller = Robolectric.buildActivity(TestActivity.class).setup();
    activity = controller.get();
    engine = attachEngine(activity);
    GrantBridge.context = app;
    GrantBridge.resetRecord();
  }

  @After
  public void tearDown() {
    for (GrantPlugin plugin : engines) plugin.onDetachedFromActivity();
    ShadowLooper.idleMainLooper();
    GrantBridge.context = null;
  }

  @Test
  public void unwatchEngineStopsOnlyThatEnginesReceivers() {
    String action = "com.t_tech_app.grant.TEST";
    int[] events = new int[2];
    GrantBridge.watchBroadcast(1, action, () -> events[0]++);
    long other = GrantBridge.watchBroadcast(2, action, () -> events[1]++);

    GrantBridge.unwatchEngine(1);
    app.sendBroadcast(new Intent(action).setPackage(app.getPackageName()));
    ShadowLooper.idleMainLooper();

    assertEquals(0, events[0]);
    assertEquals(1, events[1]);
    GrantBridge.unwatch(other);
  }

  @Test
  public void dialogShownBeforeAndroid17() {
    long quick = 100;
    long answered = GrantBridge.ANSWER_MILLIS;
    // The screen stayed long enough for the user to answer.
    assertTrue(GrantBridge.dialogShown(36, true, true, answered, true, false));
    assertTrue(GrantBridge.dialogShown(36, true, true, answered, false, false));
    // Android answered on its own: no dialog, whether it denied or granted.
    assertFalse(GrantBridge.dialogShown(36, true, true, quick, true, false));
    assertFalse(GrantBridge.dialogShown(36, true, true, quick, false, false));
    // The rationale flag is on only while Android still asks.
    assertTrue(GrantBridge.dialogShown(36, true, true, quick, true, true));
    // Whether the activity paused says nothing before Android 17.
    assertFalse(GrantBridge.dialogShown(36, true, false, quick, true, false));
  }

  @Test
  public void dialogShownOnAndroid17() {
    long quick = 100;
    long answered = GrantBridge.ANSWER_MILLIS;
    // Android skipped the permission screen: no dialog, however long it took.
    assertFalse(GrantBridge.dialogShown(37, true, false, answered, true, false));
    assertFalse(GrantBridge.dialogShown(37, true, false, quick, false, false));
    // The screen started and a permission is still denied: Android asked.
    assertTrue(GrantBridge.dialogShown(37, true, true, quick, true, false));
    // Every permission granted: the user, or Android with the group.
    assertTrue(GrantBridge.dialogShown(37, true, true, answered, false, false));
    assertFalse(GrantBridge.dialogShown(37, true, true, quick, false, false));
    // Without the focus at the start, the pause says nothing.
    assertTrue(GrantBridge.dialogShown(37, false, false, answered, true, false));
    assertFalse(GrantBridge.dialogShown(37, false, true, quick, true, false));
  }

  @Test
  public void statesTellNeverRequestedFromDenied() {
    shadowOf(app).grantPermissions(MIC);
    assertEquals("ng", GrantBridge.states(CAMERA + "\n" + MIC));
    request(CAMERA);
    answer(new String[] {CAMERA}, PackageManager.PERMISSION_DENIED);
    assertEquals("dg", GrantBridge.states(CAMERA + "\n" + MIC));
  }

  @Test
  public void theRecordIsKeptOutOfBackupsAndReadAgain() {
    request(CAMERA);
    answer(new String[] {CAMERA}, PackageManager.PERMISSION_DENIED);
    File record = new File(app.getNoBackupFilesDir(), "com.t_tech_app.grant.requested");
    assertTrue(record.exists());
    GrantBridge.resetRecord();
    assertEquals("d", GrantBridge.states(CAMERA));
  }

  @Test
  public void anUnreadableRecordIsReadAgainLater() throws Exception {
    File record = new File(app.getNoBackupFilesDir(), "com.t_tech_app.grant.requested");
    // A directory in its place cannot be read as a file.
    record.delete();
    assertTrue(record.mkdirs());
    assertEquals("n", GrantBridge.states(CAMERA));
    request(CAMERA);
    answer(new String[] {CAMERA}, PackageManager.PERMISSION_DENIED);
    assertTrue(record.isDirectory());
    assertTrue(record.delete());
    Files.write(record.toPath(), CAMERA.getBytes(StandardCharsets.UTF_8));
    assertEquals("d", GrantBridge.states(CAMERA));
  }

  @Test
  public void firstRequestReportsTheDialog() {
    request(CAMERA);
    assertEquals(CAMERA, shadowOf(activity).getLastRequestedPermission().requestedPermissions[0]);
    shadowOf(app).grantPermissions(CAMERA);
    answer(new String[] {CAMERA}, PackageManager.PERMISSION_GRANTED);
    assertEquals(List.of("g:s"), results);
  }

  @Test
  public void grantedPermissionsAreNotRequested() {
    shadowOf(app).grantPermissions(CAMERA);
    request(CAMERA);
    assertEquals(List.of("g:n"), results);
  }

  @Test
  public void aQuickDenialReportsNoDialog() {
    request(CAMERA);
    answer(new String[] {CAMERA}, PackageManager.PERMISSION_DENIED);
    // Robolectric reports no rationale, as after "Don't ask again", and
    // Android answers on its own at once.
    request(CAMERA);
    answerAtOnce(new String[] {CAMERA}, PackageManager.PERMISSION_DENIED);
    assertEquals(List.of("d:s", "d:n"), results);
  }

  @Test
  public void aQuickGrantReportsNoDialog() {
    // Android grants a permission with another of its group.
    request(CAMERA);
    shadowOf(app).grantPermissions(CAMERA);
    answerAtOnce(new String[] {CAMERA}, PackageManager.PERMISSION_GRANTED);
    assertEquals(List.of("g:n"), results);
  }

  @Test
  public void theRationaleReportsAQuickAnswer() {
    request(CAMERA);
    shadowOf(app.getPackageManager()).setShouldShowRequestPermissionRationale(CAMERA, true);
    answerAtOnce(new String[] {CAMERA}, PackageManager.PERMISSION_DENIED);
    assertEquals(List.of("d:s"), results);
  }

  @Test
  public void grantedPermissionsSayNothingAboutTheDialog() {
    shadowOf(app).grantPermissions(MIC);
    request(CAMERA);
    answer(new String[] {CAMERA}, PackageManager.PERMISSION_DENIED);
    // Camera can no longer be asked for; the granted microphone must not make
    // the result say that a dialog was shown.
    request(CAMERA + "\n" + MIC);
    assertEquals(CAMERA, shadowOf(activity).getLastRequestedPermission().requestedPermissions[0]);
    assertEquals(1, shadowOf(activity).getLastRequestedPermission().requestedPermissions.length);
    answerAtOnce(new String[] {CAMERA}, PackageManager.PERMISSION_DENIED);
    assertEquals(List.of("d:s", "dg:n"), results);
  }

  @Test
  public void theUpgradeToPreciseLocationAsksForApproximateLocationToo() {
    shadowOf(app).grantPermissions(COARSE);
    request(FINE + "\n" + COARSE);
    // Android 12 and later may ignore precise location alone.
    assertEquals(
        List.of(FINE, COARSE),
        List.of(shadowOf(activity).getLastRequestedPermission().requestedPermissions));
    shadowOf(app).grantPermissions(FINE);
    answer(new String[] {FINE, COARSE}, PackageManager.PERMISSION_GRANTED);
    assertEquals(List.of("gg:s"), results);
  }

  @Test
  public void preciseLocationAloneStaysAlone() {
    shadowOf(app).grantPermissions(COARSE);
    request(FINE);
    assertEquals(
        List.of(FINE),
        List.of(shadowOf(activity).getLastRequestedPermission().requestedPermissions));
    answer(new String[] {FINE}, PackageManager.PERMISSION_DENIED);
    assertEquals(List.of("d:s"), results);
  }

  @Test
  public void requestsWaitForEachOther() {
    GrantBridge.request(CAMERA, results::add);
    GrantBridge.request(MIC, results::add);
    ShadowLooper.idleMainLooper();
    assertEquals(CAMERA, shadowOf(activity).getLastRequestedPermission().requestedPermissions[0]);
    answer(new String[] {CAMERA}, PackageManager.PERMISSION_DENIED);
    assertEquals(MIC, shadowOf(activity).getLastRequestedPermission().requestedPermissions[0]);
    answer(new String[] {MIC}, PackageManager.PERMISSION_DENIED);
    assertEquals(List.of("d:s", "d:s"), results);
  }

  @Test
  public void theSameRequestWhileOneRunsSharesItsResult() {
    GrantBridge.request(CAMERA, results::add);
    ShadowLooper.idleMainLooper();
    GrantBridge.request(CAMERA, results::add);
    ShadowLooper.idleMainLooper();
    answer(new String[] {CAMERA}, PackageManager.PERMISSION_DENIED);
    assertEquals(List.of("d:s", "d:s"), results);
    // A new request asks again.
    request(CAMERA);
    assertEquals(2, results.size());
    answer(new String[] {CAMERA}, PackageManager.PERMISSION_DENIED);
    assertEquals(List.of("d:s", "d:s", "d:s"), results);
  }

  @Test
  public void theSameRequestWhileOneWaitsSharesItsResult() {
    GrantBridge.request(MIC, r -> {});
    GrantBridge.request(CAMERA, results::add);
    GrantBridge.request(CAMERA, results::add);
    ShadowLooper.idleMainLooper();
    answer(new String[] {MIC}, PackageManager.PERMISSION_DENIED);
    assertEquals(CAMERA, shadowOf(activity).getLastRequestedPermission().requestedPermissions[0]);
    answer(new String[] {CAMERA}, PackageManager.PERMISSION_DENIED);
    assertEquals(List.of("d:s", "d:s"), results);
  }

  @Test
  public void aRequestForOtherPermissionsIsNotShared() {
    GrantBridge.request(FINE + "\n" + COARSE, results::add);
    GrantBridge.request(FINE, results::add);
    ShadowLooper.idleMainLooper();
    answer(new String[] {FINE, COARSE}, PackageManager.PERMISSION_DENIED);
    assertEquals(List.of("dd:s"), results);
    answer(new String[] {FINE}, PackageManager.PERMISSION_DENIED);
    assertEquals(List.of("dd:s", "d:s"), results);
  }

  @Test
  public void aSharedRequestThatFailsTellsEveryCaller() {
    engine.onDetachedFromActivity();
    GrantBridge.request(CAMERA, results::add);
    GrantBridge.request(CAMERA, results::add);
    ShadowLooper.idleMainLooper();
    assertEquals(2, results.size());
    assertTrue(results.get(0).startsWith("e:"));
    assertEquals(results.get(0), results.get(1));
    // The next request runs.
    attachEngine(activity);
    request(CAMERA);
    answer(new String[] {CAMERA}, PackageManager.PERMISSION_DENIED);
    assertEquals("d:s", results.get(2));
  }

  @Test
  public void theActivityBelowCanAskOnceTheOneOnTopIsGone() {
    GrantPlugin top = attachEngine(newActivity());
    top.onDetachedFromActivity();
    shadowOf(app.getPackageManager()).setShouldShowRequestPermissionRationale(CAMERA, true);
    assertTrue(GrantBridge.shouldShowRationale(CAMERA));
    request(CAMERA);
    assertEquals(CAMERA, requested(activity));
    answer(new String[] {CAMERA}, PackageManager.PERMISSION_DENIED);
    assertEquals(List.of("d:s"), results);
    GrantBridge.startForResult(ENABLE, results::add);
    ShadowLooper.idleMainLooper();
    assertEquals(List.of(ENABLE), activity.started);
  }

  @Test
  public void theActivityWithTheFocusAsksWhenTwoAreSideBySide() {
    controller.pause().resume();
    TestActivity other = newActivity();
    attachEngine(other);
    controller.windowFocusChanged(true);
    GrantBridge.request(CAMERA, results::add);
    GrantBridge.startForResult(ENABLE, results::add);
    ShadowLooper.idleMainLooper();
    assertEquals(CAMERA, requested(activity));
    assertNull(shadowOf(other).getLastRequestedPermission());
    assertEquals(List.of(ENABLE), activity.started);
    assertEquals(List.of(), other.started);
  }

  @Test
  public void theActivityThatCameToTheFrontAsksBeforeItHasTheFocus() {
    controller.pause();
    ActivityController<TestActivity> behind =
        Robolectric.buildActivity(TestActivity.class).setup().windowFocusChanged(true);
    attachEngine(behind.get());
    // The app brings the activity that it opened first back to the front.
    behind.pause();
    controller.resume();
    GrantBridge.request(CAMERA, results::add);
    GrantBridge.startForResult(ENABLE, results::add);
    ShadowLooper.idleMainLooper();
    assertEquals(CAMERA, requested(activity));
    assertNull(shadowOf(behind.get()).getLastRequestedPermission());
    assertEquals(List.of(ENABLE), activity.started);
    assertEquals(List.of(), behind.get().started);
  }

  @Test
  public void anActivityRecreatedBehindDoesNotAsk() {
    ActivityController<TestActivity> behind = Robolectric.buildActivity(TestActivity.class);
    attachEngine(behind.get());
    // Android resumes it and pauses it at once.
    behind.setup().pause();
    request(CAMERA);
    assertEquals(CAMERA, requested(activity));
    assertNull(shadowOf(behind.get()).getLastRequestedPermission());
  }

  @Test
  public void theActivityThatWasInFrontLastAsksWhileAnotherAppIsInFront() {
    controller.pause();
    ActivityController<TestActivity> behind =
        Robolectric.buildActivity(TestActivity.class).setup();
    attachEngine(behind.get());
    behind.pause();
    controller.resume().pause();
    request(CAMERA);
    assertEquals(CAMERA, requested(activity));
    assertNull(shadowOf(behind.get()).getLastRequestedPermission());
  }

  @Test
  public void theActivityBelowCanAskWhileTheOneOnTopCloses() {
    Activity closing =
        Robolectric.buildActivity(TestActivity.class).setup().windowFocusChanged(true).get();
    GrantPlugin top = attachEngine(closing);
    closing.finish();
    GrantBridge.request(CAMERA, results::add);
    GrantBridge.startForResult(ENABLE, results::add);
    ShadowLooper.idleMainLooper();
    assertEquals(CAMERA, requested(activity));
    // Android destroys the closing activity later. The dialogs are not its own.
    top.onDetachedFromActivity();
    ShadowLooper.idleMainLooper();
    assertEquals(List.of(), results);
    answer(new String[] {CAMERA}, PackageManager.PERMISSION_DENIED);
    answerActivityResult(Activity.RESULT_OK);
    assertEquals(List.of("d:s", "ok"), results);
  }

  @Test
  public void theDialogOfAnActivityThatWentAwayAnswersEveryCaller() {
    Activity asking = newActivity();
    GrantPlugin top = attachEngine(asking);
    GrantBridge.request(CAMERA, r -> results.add("first " + r));
    ShadowLooper.idleMainLooper();
    assertEquals(CAMERA, requested(asking));
    // Android keeps the dialog open.
    top.onDetachedFromActivity();
    GrantBridge.request(CAMERA, r -> results.add("second " + r));
    GrantBridge.request(MIC, r -> results.add("microphone " + r));
    ShadowLooper.idleMainLooper();
    assertEquals(List.of(), results);
    assertNull(shadowOf(activity).getLastRequestedPermission());
    // The user answers, which brings the activity below to the front.
    shadowOf(app).grantPermissions(CAMERA);
    controller.pause();
    new Handler(Looper.getMainLooper()).post(() -> controller.resume().pause().resume());
    ShadowLooper.idleMainLooper();
    assertEquals(List.of("first g:s", "second g:s"), results);
    assertEquals(MIC, requested(activity));
  }

  @Test
  public void theAnswerComesWhenOnlyTheFocusComesBack() {
    GrantPlugin top = attachEngine(newActivity());
    request(CAMERA);
    // The activity below is in front already, but gets the focus only after
    // Android destroyed the one on top.
    top.onDetachedFromActivity();
    ShadowLooper.idleMainLooper();
    assertEquals(List.of(), results);
    controller.windowFocusChanged(true);
    ShadowLooper.idleMainLooper();
    assertEquals(List.of("d:s"), results);
    assertNull(shadowOf(activity).getLastRequestedPermission());
  }

  @Test
  public void theDialogAnsweredBeforeItsActivityWentAwayIsNotShownAgain() {
    GrantPlugin top = attachEngine(newActivity());
    controller.pause();
    request(CAMERA);
    // The answer brings the activity below to the front. Android destroys the
    // one on top, which cannot get the result, only after that.
    controller.resume();
    ShadowLooper.idleMainLooper();
    assertEquals(List.of(), results);
    top.onDetachedFromActivity();
    assertEquals(List.of("d:s"), results);
    ShadowLooper.idleMainLooper();
    assertNull(shadowOf(activity).getLastRequestedPermission());
  }

  @Test
  public void anActivityThatHasTheFocusAnswersAtOnce() {
    GrantPlugin top = attachEngine(newActivity());
    request(CAMERA);
    controller.windowFocusChanged(true);
    top.onDetachedFromActivity();
    assertEquals(List.of("d:s"), results);
    ShadowLooper.idleMainLooper();
    assertNull(shadowOf(activity).getLastRequestedPermission());
    // The next request runs.
    request(MIC);
    assertEquals(MIC, requested(activity));
  }

  @Test
  public void anActivityRecreatedBehindTheDialogDoesNotAnswer() {
    GrantPlugin top = attachEngine(newActivity());
    request(CAMERA);
    top.onDetachedFromActivity();
    // Android resumes the new activity and pauses it at once.
    engine.onDetachedFromActivityForConfigChanges();
    ActivityController<TestActivity> recreated = Robolectric.buildActivity(TestActivity.class);
    recreated.create();
    engine.onReattachedToActivityForConfigChanges(binding(recreated.get()));
    recreated.start().resume().pause();
    ShadowLooper.idleMainLooper();
    assertEquals(List.of(), results);
    // The user answers.
    recreated.resume();
    ShadowLooper.idleMainLooper();
    assertEquals(List.of("d:s"), results);
  }

  @Test
  public void everyActivityGoingAwayEndsTheRequest() {
    GrantPlugin top = attachEngine(newActivity());
    for (int i = 0; i < 2; i++) GrantBridge.request(CAMERA, results::add);
    ShadowLooper.idleMainLooper();
    top.onDetachedFromActivity();
    assertEquals(List.of(), results);
    engine.onDetachedFromActivity();
    assertEquals(2, results.size());
    for (String result : results) assertTrue(result.startsWith("e:"));
  }

  @Test
  public void anotherActivityGoingAwayEndsNothing() {
    attachEngine(
        Robolectric.buildActivity(TestActivity.class).setup().windowFocusChanged(true).get());
    GrantBridge.request(CAMERA, results::add);
    GrantBridge.startForResult(ENABLE, results::add);
    ShadowLooper.idleMainLooper();
    // Android can destroy the activity below to free memory.
    engine.onDetachedFromActivity();
    ShadowLooper.idleMainLooper();
    assertEquals(List.of(), results);
    answer(new String[] {CAMERA}, PackageManager.PERMISSION_DENIED);
    answerActivityResult(Activity.RESULT_CANCELED);
    assertEquals(List.of("d:s", "canceled"), results);
  }

  @Test
  public void anActivityStaysWhileOneOfItsEnginesIsAttached() {
    GrantPlugin second = attachEngine(activity);
    GrantBridge.request(CAMERA, results::add);
    GrantBridge.startForResult(ENABLE, results::add);
    ShadowLooper.idleMainLooper();
    second.onDetachedFromActivity();
    ShadowLooper.idleMainLooper();
    assertEquals(List.of(), results);
    engine.onDetachedFromActivity();
    ShadowLooper.idleMainLooper();
    assertEquals(2, results.size());
    assertTrue(results.get(0).startsWith("e:"));
    assertEquals("gone", results.get(1));
  }

  @Test
  public void aRecreatedActivityGetsTheResults() {
    GrantBridge.request(CAMERA, results::add);
    GrantBridge.startForResult(ENABLE, results::add);
    ShadowLooper.idleMainLooper();
    engine.onDetachedFromActivityForConfigChanges();
    engine.onReattachedToActivityForConfigChanges(binding(newActivity()));
    ShadowLooper.idleMainLooper();
    assertEquals(List.of(), results);
    answer(new String[] {CAMERA}, PackageManager.PERMISSION_DENIED);
    answerActivityResult(Activity.RESULT_OK);
    assertEquals(List.of("d:s", "ok"), results);
  }

  @Test
  public void aRecreatedActivityGoingAwayEndsTheRequestAndTheActivityResult() {
    GrantBridge.request(CAMERA, results::add);
    GrantBridge.startForResult(ENABLE, results::add);
    ShadowLooper.idleMainLooper();
    // An engine that is not kept ends with the old activity, and the new
    // activity starts another one.
    engine.onDetachedFromActivityForConfigChanges();
    GrantPlugin next = attachEngine(newActivity());
    next.onDetachedFromActivity();
    ShadowLooper.idleMainLooper();
    assertEquals(2, results.size());
    assertTrue(results.get(0).startsWith("e:"));
    assertEquals("gone", results.get(1));
  }

  @Test
  public void withoutActivityTheRequestFails() {
    engine.onDetachedFromActivity();
    request(CAMERA);
    assertEquals(1, results.size());
    assertTrue(results.get(0).startsWith("e:"));
  }

  @Test
  public void otherRequestCodesAreIgnored() {
    assertFalse(GrantBridge.RESULTS.onRequestPermissionsResult(1, new String[0], new int[0]));
  }

  @Test
  public void anInterruptedRequestReportsTheDialog() {
    request(CAMERA);
    answerAtOnce(new String[0], PackageManager.PERMISSION_DENIED);
    assertEquals(List.of("d:s"), results);
  }

  @Test
  public void theActivityGoingAwayEndsTheRequestAndTheActivityResult() {
    request(CAMERA);
    GrantBridge.startForResult(ENABLE, results::add);
    ShadowLooper.idleMainLooper();
    engine.onDetachedFromActivity();
    ShadowLooper.idleMainLooper();
    assertEquals(2, results.size());
    assertTrue(results.get(0).startsWith("e:"));
    assertEquals("gone", results.get(1));
    // The next request runs.
    attachEngine(newActivity());
    request(MIC);
    answer(new String[] {MIC}, PackageManager.PERMISSION_DENIED);
    assertEquals("d:s", results.get(2));
  }

  @Test
  public void anActivityResultReportsOkOrCanceled() {
    GrantBridge.startForResult(ENABLE, results::add);
    ShadowLooper.idleMainLooper();
    assertEquals(List.of(ENABLE), activity.started);
    assertTrue(
        GrantBridge.ACTIVITY_RESULTS.onActivityResult(
            GrantBridge.ACTIVITY_REQUEST_CODE, Activity.RESULT_OK, null));
    GrantBridge.startForResult(ENABLE, results::add);
    ShadowLooper.idleMainLooper();
    GrantBridge.ACTIVITY_RESULTS.onActivityResult(
        GrantBridge.ACTIVITY_REQUEST_CODE, Activity.RESULT_CANCELED, null);
    assertEquals(List.of("ok", "canceled"), results);
    assertFalse(GrantBridge.ACTIVITY_RESULTS.onActivityResult(1, Activity.RESULT_OK, null));
  }

  @Test
  public void aNewActivityResultCancelsThePreviousOne() {
    GrantBridge.startForResult(ENABLE, results::add);
    GrantBridge.startForResult(ENABLE, results::add);
    ShadowLooper.idleMainLooper();
    GrantBridge.ACTIVITY_RESULTS.onActivityResult(
        GrantBridge.ACTIVITY_REQUEST_CODE, Activity.RESULT_OK, null);
    assertEquals(List.of("gone", "ok"), results);
  }

  @Test
  public void anActivityResultWithoutActivityFails() {
    engine.onDetachedFromActivity();
    GrantBridge.startForResult(ENABLE, results::add);
    ShadowLooper.idleMainLooper();
    assertEquals(1, results.size());
    assertTrue(results.get(0).startsWith("e:"));
  }

  @Test
  public void opensTheAppSettingsPage() {
    assertTrue(GrantBridge.openAppSettings());
    Intent intent = shadowOf(activity).getNextStartedActivity();
    assertEquals(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, intent.getAction());
    assertEquals("package:" + app.getPackageName(), intent.getDataString());
  }

  @Test
  public void opensAScreenWithoutPackage() {
    assertTrue(GrantBridge.openSettings("android.settings.X", false, true));
    Intent intent = shadowOf(activity).getNextStartedActivity();
    assertEquals("android.settings.X", intent.getAction());
    assertEquals(null, intent.getData());
  }

  @Test
  public void aMissingScreenFallsBackToTheAppPageOnlyWhenAsked() {
    shadowOf(app).checkActivities(true);
    assertFalse(GrantBridge.openSettings("android.settings.MISSING", false, false));
  }

  @Test
  public void versionAndManifest() {
    assertEquals(34, GrantBridge.sdkInt());
    assertTrue(GrantBridge.targetSdk() > 0);
    assertFalse(GrantBridge.declaredPermissions().contains(CAMERA));
    GrantBridge.context = null;
    assertEquals(0, GrantBridge.targetSdk());
    assertEquals("", GrantBridge.declaredPermissions());
    assertFalse(GrantBridge.openAppSettings());
  }

  private static TestActivity newActivity() {
    return Robolectric.buildActivity(TestActivity.class).setup().get();
  }

  /** The plugin of a new engine, which attaches to {@code activity}. */
  private GrantPlugin attachEngine(Activity activity) {
    GrantPlugin plugin = new GrantPlugin();
    plugin.onAttachedToActivity(binding(activity));
    engines.add(plugin);
    return plugin;
  }

  private static ActivityPluginBinding binding(Activity activity) {
    return (ActivityPluginBinding)
        Proxy.newProxyInstance(
            GrantBridgeTest.class.getClassLoader(),
            new Class<?>[] {ActivityPluginBinding.class},
            (proxy, method, args) -> method.getName().equals("getActivity") ? activity : null);
  }

  /** The permission {@code activity} asked for last. */
  private static String requested(Activity activity) {
    return shadowOf(activity).getLastRequestedPermission().requestedPermissions[0];
  }

  private void request(String permissions) {
    GrantBridge.request(permissions, results::add);
    ShadowLooper.idleMainLooper();
  }

  /** Answers as the user does, after reading the dialog. */
  private void answer(String[] permissions, int result) {
    ShadowLooper.idleMainLooper(GrantBridge.ANSWER_MILLIS, TimeUnit.MILLISECONDS);
    answerAtOnce(permissions, result);
  }

  private static void answerActivityResult(int resultCode) {
    GrantBridge.ACTIVITY_RESULTS.onActivityResult(
        GrantBridge.ACTIVITY_REQUEST_CODE, resultCode, null);
  }

  /** Answers as Android does without a dialog. */
  private void answerAtOnce(String[] permissions, int result) {
    int[] results = new int[permissions.length];
    java.util.Arrays.fill(results, result);
    GrantBridge.RESULTS.onRequestPermissionsResult(GrantBridge.REQUEST_CODE, permissions, results);
    ShadowLooper.idleMainLooper();
  }
}
