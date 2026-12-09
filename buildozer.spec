[app]
title = NSE Pro Screener
package.name = nsescreener
package.domain = org.test
source.dir = .
source.include_exts = py,png,jpg,kv,atlas,json,ttf,so
version = 0.2

requirements = python3,cython,kivy==2.3.0,kivymd==1.1.1,pillow,openssl,requests,urllib3,charset-normalizer==2.1.1,idna,certifi,screener_core

p4a.local_recipes = ./recipes

orientation = portrait
fullscreen = 0

android.permissions = INTERNET,ACCESS_NETWORK_STATE

# Target Android 15 (clears "older Android" warning on Android 15/16)
android.api = 35
android.minapi = 21
android.ndk = 25b
android.accept_sdk_license = True
android.archs = arm64-v8a,armeabi-v7a

p4a.branch = v2024.01.21

[buildozer]
log_level = 2
warn_on_root = 1
