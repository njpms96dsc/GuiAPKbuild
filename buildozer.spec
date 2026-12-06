[app]
title = MyApp
package.name = myapp
package.domain = org.test
source.dir = .
source.include_exts = py,png,jpg,kv,atlas,json,ttf
version = 0.1

# Tailored specifically for your imports (KivyMD + Requests + SSL)
#requirements = python3,kivy==2.3.0,kivymd==1.1.1,pillow,requests,urllib3,charset-normalizer,idna,certifi
requirements = python3==3.11.6,hostpython3==3.11.6,kivy==2.3.0,kivymd==1.1.1,pillow,requests,urllib3,charset-normalizer,idna,certifi


# Orientation & Fullscreen
orientation = portrait
fullscreen = 0

# Permissions (Required for requests)
android.permissions = INTERNET,ACCESS_NETWORK_STATE

# Android SDK / NDK settings
android.api = 33
android.minapi = 21
android.ndk = 25b
android.accept_sdk_license = True
android.archs = arm64-v8a,armeabi-v7a

# Keep python-for-android on a stable release
p4a.branch = master

[buildozer]
log_level = 2
warn_on_root = 1
