[app]
title = NSE Pro Screener
package.name = nseproscreener
package.domain = org.nsepro
source.dir = .
source.include_exts = py,png,jpg,kv,atlas,json,ttf
version = 0.1

requirements = python3,kivy==2.3.0,kivymd==1.1.1,pillow,requests,urllib3,charset-normalizer,idna,certifi

orientation = portrait
fullscreen = 0

android.permissions = INTERNET,ACCESS_NETWORK_STATE

android.api = 33
android.minapi = 21
android.ndk = 25b
android.accept_sdk_license = True
android.archs = arm64-v8a

p4a.branch = master

[buildozer]
log_level = 2
warn_on_root = 1
