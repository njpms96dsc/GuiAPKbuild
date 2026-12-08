[app]
title = NSE Pro Screener
package.name = nsescreener
package.domain = org.test
source.dir = .
source.include_exts = py,png,jpg,kv,atlas,json,ttf
version = 0.2

# Kivy 2.3.2 supports Python 3.14 used by p4a v2026.05.09
requirements = python3,kivy==2.3.2,kivymd==1.1.1,pillow,openssl,requests,urllib3,charset-normalizer==2.1.1,idna,certifi

# Orientation & Fullscreen
orientation = portrait
fullscreen = 0

# Permissions (Required for requests)
android.permissions = INTERNET,ACCESS_NETWORK_STATE

# Modern Android SDK / NDK settings (removes "older Android" warning)
android.api = 36
android.minapi = 24
android.ndk = 28c
android.ndk_api = 24
android.accept_sdk_license = True
android.archs = arm64-v8a,armeabi-v7a

# Stable p4a release branch (v2026.05.09)
p4a.branch = master

[buildozer]
log_level = 2
warn_on_root = 1
