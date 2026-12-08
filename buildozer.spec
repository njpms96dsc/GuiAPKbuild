[app]
title = NSE Pro Screener
package.name = nsescreener
package.domain = org.test
source.dir = .
source.include_exts = py,png,jpg,kv,atlas,json,ttf
version = 0.1

# Tailored specifically for KivyMD 1.1.1 + Requests + SSL
requirements = python3,kivy==2.3.0,kivymd==1.1.1,pillow,openssl,requests,urllib3,charset-normalizer==2.1.1,idna,certifi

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

# Pin python-for-android to stable release matching Python 3.11 & NDK 25b
p4a.branch = v2024.01.21

[buildozer]
log_level = 2
warn_on_root = 1
