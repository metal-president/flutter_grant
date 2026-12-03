group = "com.t_tech_app.grant_location_gms"
version = "0.4.0"

buildscript {
    repositories {
        google()
        mavenCentral()
    }

    dependencies {
        classpath("com.android.tools.build:gradle:9.3.1")
    }
}

allprojects {
    repositories {
        google()
        mavenCentral()
    }
}

plugins {
    id("com.android.library")
}

android {
    namespace = "com.t_tech_app.grant_location_gms"

    compileSdk = 36

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        minSdk = 24
    }

    testOptions {
        unitTests {
            isIncludeAndroidResources = true
            all {
                it.testLogging {
                    events("passed", "skipped", "failed")
                }
            }
        }
    }

    lint {
        // CI runs lintDebug for this check only: every API above minSdk must
        // sit behind a Build.VERSION.SDK_INT check.
        checkOnly += "NewApi"
        abortOnError = true
    }
}

dependencies {
    // Play Services location: the settings dialog that turns location on.
    // `api` so the bindings generator sees these classes too.
    api("com.google.android.gms:play-services-location:21.4.0")
    testImplementation("junit:junit:4.13.2")
    testImplementation("org.robolectric:robolectric:4.18.1")
}
