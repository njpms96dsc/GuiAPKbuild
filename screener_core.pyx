## cython: language_level=3
import json
import os
import threading
import time
import traceback
import uuid
from datetime import datetime, timedelta, timezone
import requests

from kivy.clock import Clock, mainthread
from kivy.lang import Builder
from kivy.metrics import dp
from kivy.utils import platform
from kivymd.app import MDApp
from kivymd.uix.list import ThreeLineAvatarIconListItem, IconLeftWidget
from kivymd.uix.toolbar import MDTopAppBar

# ==============================================================================
# 1. CHANGEABLE EXPIRY DATE & ACCESS CONFIG (EDIT AT TOP OF FILE)
# ==============================================================================
EXPIRY_DATE_STR = "2026-12-31"
TRIAL_API_URL = ""
TRIAL_DAYS = 7

# ==============================================================================
# 2. HARDCODED NSE SYMBOLS
# ==============================================================================
SYMBOLS = [
    "ADANIENT.NS", "ADANIPORTS.NS", "APOLLOHOSP.NS", "ASIANPAINT.NS", "AXISBANK.NS",
    "BAJAJ-AUTO.NS", "BAJFINANCE.NS", "BAJAJFINSV.NS", "BEL.NS", "BHARTIARTL.NS",
    "CIPLA.NS", "COALINDIA.NS", "DRREDDY.NS", "EICHERMOT.NS", "ETERNAL.NS",
    "GRASIM.NS", "HCLTECH.NS", "HDFCBANK.NS", "HDFCLIFE.NS", "HINDALCO.NS",
    "HINDUNILVR.NS", "ICICIBANK.NS", "ITC.NS", "INFY.NS", "INDIGO.NS",
    "JSWSTEEL.NS", "JIOFIN.NS", "KOTAKBANK.NS", "LT.NS", "M&M.NS",
    "MARUTI.NS", "MAXHEALTH.NS", "NTPC.NS", "NESTLEIND.NS", "ONGC.NS",
    "POWERGRID.NS", "RELIANCE.NS", "SBILIFE.NS", "SHRIRAMFIN.NS", "SBIN.NS",
    "SUNPHARMA.NS", "TCS.NS", "TATACONSUM.NS", "TMPV.NS", "TATASTEEL.NS",
    "TECHM.NS", "TITAN.NS", "TRENT.NS", "ULTRACEMCO.NS", "WIPRO.NS",
]

VOL_PRESETS = ["0.0", "1.0", "1.5", "2.0", "3.0"]

IST = timezone(timedelta(hours=5, minutes=30))
YAHOO_CHART_BASES = [
    "https://query1.finance.yahoo.com/v8/finance/chart",
    "https://query2.finance.yahoo.com/v8/finance/chart",
]

KV = """
MDBoxLayout:
    orientation: "vertical"
    md_bg_color: app.theme_cls.bg_dark

    MDTopAppBar:
        title: "NSE Pro Screener"
        elevation: 2
        right_action_items: [["shield-check", lambda x: app.show_access_info()]]

    MDCard:
        orientation: "vertical"
        padding: "12dp"
        spacing: "8dp"
        size_hint_y: None
        height: "256dp"
        radius: [0, 0, 12, 12]

        MDBoxLayout:
            spacing: "8dp"
            size_hint_y: None
            height: "38dp"

            MDRaisedButton:
                id: btn_1m
                text: "1m Scalp"
                size_hint_x: 0.33
                on_release: app.set_timeframe("5d", "1m", self)

            MDRaisedButton:
                id: btn_5m
                text: "5m Intraday"
                size_hint_x: 0.33
                on_release: app.set_timeframe("5d", "5m", self)

            MDRaisedButton:
                id: btn_1d
                text: "1d Swing"
                md_bg_color: app.theme_cls.accent_color
                size_hint_x: 0.33
                on_release: app.set_timeframe("6mo", "1d", self)

        MDBoxLayout:
            spacing: "6dp"
            size_hint_y: None
            height: "38dp"

            MDRaisedButton:
                id: vol_btn_0_0
                text: "0x"
                size_hint_x: 0.2
                font_size: "12sp"
                on_release: app.set_vol_preset("0.0", self)

            MDRaisedButton:
                id: vol_btn_1_0
                text: "1.0x"
                size_hint_x: 0.2
                font_size: "12sp"
                on_release: app.set_vol_preset("1.0", self)

            MDRaisedButton:
                id: vol_btn_1_5
                text: "1.5x"
                size_hint_x: 0.2
                font_size: "12sp"
                on_release: app.set_vol_preset("1.5", self)

            MDRaisedButton:
                id: vol_btn_2_0
                text: "2.0x"
                size_hint_x: 0.2
                font_size: "12sp"
                on_release: app.set_vol_preset("2.0", self)

            MDRaisedButton:
                id: vol_btn_3_0
                text: "3.0x"
                size_hint_x: 0.2
                font_size: "12sp"
                on_release: app.set_vol_preset("3.0", self)

        MDBoxLayout:
            spacing: "12dp"
            size_hint_y: None
            height: "44dp"

            MDTextField:
                id: vol_input
                hint_text: "Min Vol (0 = Any)"
                text: "1.5"
                input_filter: "float"
                size_hint_x: 0.42
                font_size: "13sp"
                pos_hint: {"center_y": .5}
                on_text: app.on_custom_vol_text(self.text)

            MDBoxLayout:
                size_hint_x: 0.58
                spacing: "6dp"

                MDLabel:
                    text: "NiftyGate RS:"
                    halign: "right"
                    font_style: "Caption"
                    pos_hint: {"center_y": .5}

                MDSwitch:
                    id: nifty_switch
                    active: False
                    pos_hint: {"center_y": .5}

        MDRaisedButton:
            id: scan_btn
            text: "RUN SCREENER"
            size_hint_x: 1
            on_release: app.start_scan_thread()

    MDBoxLayout:
        id: nifty_banner
        size_hint_y: None
        height: "36dp"
        padding: ["12dp", "4dp"]
        md_bg_color: 0.15, 0.15, 0.15, 1

        MDLabel:
            id: nifty_label
            text: "Nifty 50 Gate: Ready to scan"
            font_style: "Caption"
            bold: True
            theme_text_color: "Custom"
            text_color: 1, 1, 1, 1

    MDBoxLayout:
        size_hint_y: None
        height: "30dp"
        padding: ["12dp", "2dp"]
        MDLabel:
            id: status_label
            text: "Select timeframe & volume threshold, then tap Run Screener"
            font_style: "Overline"

    MDScrollView:
        MDList:
            id: results_list
"""


# ==============================================================================
# 3. CORE MATH ENGINES
# ==============================================================================
def format_signal_time(ts, interval):
    if interval == "1d" or ts is None:
        return "Daily"
    return datetime.fromtimestamp(ts, tz=IST).strftime("%H:%M")


def calculate_ema(prices, period):
    n = len(prices)
    if n < period:
        return [None] * n
    ema = [None] * n
    ema[period - 1] = sum(prices[:period]) / period
    multiplier = 2.0 / (period + 1)
    for i in range(period, n):
        ema[i] = (prices[i] - ema[i - 1]) * multiplier + ema[i - 1]
    return ema


def calculate_bollinger_bands(prices, period=20, std_dev=2.0):
    n = len(prices)
    if n < period:
        return [None] * n, [None] * n, [None] * n
    upper, mid, lower = [None] * n, [None] * n, [None] * n
    for i in range(period - 1, n):
        window = prices[i - period + 1 : i + 1]
        mean = sum(window) / period
        sd = (sum((x - mean) ** 2 for x in window) / period) ** 0.5
        mid[i], upper[i], lower[i] = mean, mean + (std_dev * sd), mean - (std_dev * sd)
    return upper, mid, lower


def calculate_dmi(highs, lows, closes, period=14):
    n = len(closes)
    if n <= period:
        return [None] * n, [None] * n
    tr_items, plus_dm_items, minus_dm_items = [], [], []
    for i in range(1, n):
        tr1 = highs[i] - lows[i]
        tr2 = abs(highs[i] - closes[i - 1]) if closes[i - 1] is not None else 0
        tr3 = abs(lows[i] - closes[i - 1]) if closes[i - 1] is not None else 0
        tr_items.append(max(tr1, tr2, tr3))
        up_move = highs[i] - highs[i - 1]
        down_move = lows[i - 1] - lows[i]
        plus_dm_items.append(up_move if (up_move > down_move and up_move > 0) else 0)
        minus_dm_items.append(down_move if (down_move > up_move and down_move > 0) else 0)

    smoothed_tr, smoothed_plus_dm, smoothed_minus_dm = [None] * n, [None] * n, [None] * n
    smoothed_tr[period] = sum(tr_items[:period])
    smoothed_plus_dm[period] = sum(plus_dm_items[:period])
    smoothed_minus_dm[period] = sum(minus_dm_items[:period])

    for i in range(period, len(tr_items)):
        smoothed_tr[i + 1] = smoothed_tr[i] - (smoothed_tr[i] / period) + tr_items[i]
        smoothed_plus_dm[i + 1] = smoothed_plus_dm[i] - (smoothed_plus_dm[i] / period) + plus_dm_items[i]
        smoothed_minus_dm[i + 1] = smoothed_minus_dm[i] - (smoothed_minus_dm[i] / period) + minus_dm_items[i]

    plus_di, minus_di = [None] * n, [None] * n
    for i in range(period, n):
        if smoothed_tr[i] and smoothed_tr[i] != 0:
            plus_di[i] = 100 * (smoothed_plus_dm[i] / smoothed_tr[i])
            minus_di[i] = 100 * (smoothed_minus_dm[i] / smoothed_tr[i])
    return plus_di, minus_di


def calculate_macd(prices, fast=12, slow=26, signal_period=9):
    n = len(prices)
    ema_fast = calculate_ema(prices, fast)
    ema_slow = calculate_ema(prices, slow)
    macd_line = [
        (ema_fast[i] - ema_slow[i]) if (ema_fast[i] is not None and ema_slow[i] is not None) else None
        for i in range(n)
    ]
    valid_macd = [x for x in macd_line if x is not None]
    if len(valid_macd) < signal_period:
        return macd_line, [None] * n, [None] * n
    sig_valid = calculate_ema(valid_macd, signal_period)
    signal_line, hist_line = [None] * n, [None] * n
    start_idx = n - len(valid_macd)
    for i, s_val in enumerate(sig_valid):
        idx = start_idx + i
        signal_line[idx] = s_val
        if s_val is not None and macd_line[idx] is not None:
            hist_line[idx] = macd_line[idx] - s_val
    return macd_line, signal_line, hist_line


def calculate_rsi(prices, period=14):
    n = len(prices)
    if n <= period:
        return [None] * n
    rsi = [None] * n
    gains = [max(prices[i] - prices[i - 1], 0.0) for i in range(1, n)]
    losses = [max(prices[i - 1] - prices[i], 0.0) for i in range(1, n)]
    avg_gain = sum(gains[:period]) / period
    avg_loss = sum(losses[:period]) / period
    rsi[period] = 100.0 if avg_loss == 0 else 100.0 - (100.0 / (1.0 + (avg_gain / avg_loss)))
    for i in range(period, len(gains)):
        avg_gain = ((avg_gain * (period - 1)) + gains[i]) / period
        avg_loss = ((avg_loss * (period - 1)) + losses[i]) / period
        rsi[i + 1] = 100.0 if avg_loss == 0 else 100.0 - (100.0 / (1.0 + (avg_gain / avg_loss)))
    return rsi


def compute_intraday_pct_change(times, prices):
    if len(prices) < 2:
        return 0.0
    latest_dt = datetime.fromtimestamp(times[-1], tz=IST)
    same_day_prices = [
        p for ts, p in zip(times, prices)
        if datetime.fromtimestamp(ts, tz=IST).date() == latest_dt.date()
    ]
    base_price = same_day_prices[0] if len(same_day_prices) >= 2 else prices[-2]
    return ((prices[-1] - base_price) / base_price) * 100.0 if base_price else 0.0


def _bb_mid_cross_up_at(prices, bb_mid, idx):
    if idx < 1:
        return False
    p_prev, p_cur = prices[idx - 1], prices[idx]
    m_prev, m_cur = bb_mid[idx - 1], bb_mid[idx]
    if None in (p_prev, p_cur, m_prev, m_cur):
        return False
    return (p_prev <= m_prev) and (p_cur > m_cur)


def _bb_mid_cross_dn_at(prices, bb_mid, idx):
    if idx < 1:
        return False
    p_prev, p_cur = prices[idx - 1], prices[idx]
    m_prev, m_cur = bb_mid[idx - 1], bb_mid[idx]
    if None in (p_prev, p_cur, m_prev, m_cur):
        return False
    return (p_prev >= m_prev) and (p_cur < m_cur)


def _di_cross_up_at(plus_di, minus_di, idx):
    if idx < 1:
        return False
    pp, mp = plus_di[idx - 1], minus_di[idx - 1]
    pc, mc = plus_di[idx], minus_di[idx]
    if None in (pp, mp, pc, mc):
        return False
    return (pp <= mp) and (pc > mc)


def _di_cross_dn_at(plus_di, minus_di, idx):
    if idx < 1:
        return False
    pp, mp = plus_di[idx - 1], minus_di[idx - 1]
    pc, mc = plus_di[idx], minus_di[idx]
    if None in (pp, mp, pc, mc):
        return False
    return (mp <= pp) and (mc > pc)


# ==============================================================================
# 4. KIVYMD APPLICATION & ACCESS / EXPIRY GATE
# ==============================================================================
class NSEScreenerApp(MDApp):
    def build(self):
        self.theme_cls.theme_style = "Dark"
        self.theme_cls.primary_palette = "Blue"
        self.theme_cls.accent_palette = "Teal"
        self.y_range = "6mo"
        self.y_interval = "1d"
        self.is_scanning = False
        return Builder.load_string(KV)

    def apply_safe_insets(self, *args):
        if platform != "android":
            return
        try:
            from jnius import autoclass

            BuildVersion = autoclass("android.os.Build$VERSION")
            if BuildVersion.SDK_INT < 35:
                return

            PythonActivity = autoclass("org.kivy.android.PythonActivity")
            activity = PythonActivity.mActivity
            insets = activity.getWindow().getDecorView().getRootWindowInsets()
            if insets is not None:
                WindowInsetsType = autoclass("android.view.WindowInsets$Type")
                top_insets = insets.getInsets(
                    WindowInsetsType.statusBars() | WindowInsetsType.displayCutout()
                )
                nav_insets = insets.getInsets(WindowInsetsType.navigationBars())
                self.root.padding = [
                    top_insets.left,
                    top_insets.top,
                    top_insets.right,
                    nav_insets.bottom,
                ]
                return
        except Exception:
            pass

        self.root.padding = [0, dp(38), 0, dp(16)]

    def on_start(self):
        self.apply_safe_insets()
        Clock.schedule_once(self.apply_safe_insets, 0.3)
        Clock.schedule_once(self.apply_safe_insets, 1.0)
        self._highlight_vol_preset(self.root.ids.vol_input.text.strip())

        valid, msg = self.verify_access()
        self.root.ids.status_label.text = msg
        if not valid:
            self.root.ids.scan_btn.disabled = True
            self.root.ids.scan_btn.text = "ACCESS EXPIRED"

    def check_configured_expiry(self):
        if not EXPIRY_DATE_STR or not EXPIRY_DATE_STR.strip():
            return True, None
        try:
            exp_date = datetime.strptime(EXPIRY_DATE_STR.strip(), "%Y-%m-%d").date()
        except ValueError:
            return False, f"Invalid EXPIRY_DATE_STR '{EXPIRY_DATE_STR}' (use YYYY-MM-DD)."

        exp_end_ist = datetime(
            exp_date.year, exp_date.month, exp_date.day, 23, 59, 59, tzinfo=IST
        )

        try:
            from email.utils import parsedate_to_datetime
            resp = requests.head("https://google.com", timeout=5)
            srv_date = resp.headers.get("Date")
            if not srv_date:
                return False, "Could not verify server time."
            now_ist = parsedate_to_datetime(srv_date).astimezone(IST)
        except Exception:
            return False, "Internet connection required to verify app access."

        if now_ist > exp_end_ist:
            return False, f"App expired on {exp_date.isoformat()} IST."

        days_left = max(0.0, (exp_end_ist - now_ist).total_seconds() / 86400.0)
        return True, f"Valid till {exp_date.isoformat()} ({days_left:.1f}d left)"

    def verify_access(self):
        date_ok, date_msg = self.check_configured_expiry()
        if not date_ok:
            return False, date_msg

        os.makedirs(self.user_data_dir, exist_ok=True)
        state_path = os.path.join(self.user_data_dir, ".sys_license.dat")
        now = time.time()

        if not os.path.exists(state_path):
            device_id = str(uuid.uuid4())
            data = {"device_id": device_id, "start": now, "last_run": now}
            with open(state_path, "w") as f:
                json.dump(data, f)
        else:
            try:
                with open(state_path, "r") as f:
                    data = json.load(f)
            except Exception:
                return False, "License file corrupted."

        if TRIAL_API_URL:
            try:
                r = requests.post(TRIAL_API_URL, json={"device_id": data["device_id"]}, timeout=5)
                res = r.json()
                return res.get("valid", False), res.get("message", "Server verified.")
            except Exception:
                return False, "Internet required to verify license."

        if now < data.get("last_run", now):
            return False, "System clock tampering detected."

        data["last_run"] = now
        with open(state_path, "w") as f:
            json.dump(data, f)

        prefix = f"{date_msg} | " if date_msg else ""
        return True, f"{prefix}ID: {data['device_id'][:8]}"

    def show_access_info(self):
        _, msg = self.verify_access()
        self.root.ids.status_label.text = msg

    def set_timeframe(self, y_range, y_interval, active_btn):
        self.y_range = y_range
        self.y_interval = y_interval
        for btn_id in ["btn_1m", "btn_5m", "btn_1d"]:
            self.root.ids[btn_id].md_bg_color = self.theme_cls.primary_color
        active_btn.md_bg_color = self.theme_cls.accent_color

    def _preset_btn_id(self, val_str):
        mapping = {
            "0.0": "vol_btn_0_0",
            "1.0": "vol_btn_1_0",
            "1.5": "vol_btn_1_5",
            "2.0": "vol_btn_2_0",
            "3.0": "vol_btn_3_0",
        }
        return mapping.get(val_str)

    def _highlight_vol_preset(self, val_str):
        active_id = self._preset_btn_id(val_str)
        for p in VOL_PRESETS:
            btn_id = self._preset_btn_id(p)
            btn = self.root.ids[btn_id]
            btn.md_bg_color = (
                self.theme_cls.accent_color if btn_id == active_id else self.theme_cls.primary_color
            )

    def set_vol_preset(self, val_str, btn):
        self.root.ids.vol_input.text = val_str
        self._highlight_vol_preset(val_str)

    def on_custom_vol_text(self, text):
        cleaned = text.strip()
        self._highlight_vol_preset(cleaned)

    def start_scan_thread(self):
        if self.is_scanning:
            return

        valid, msg = self.verify_access()
        if not valid:
            self.root.ids.status_label.text = msg
            self.root.ids.scan_btn.disabled = True
            self.root.ids.scan_btn.text = "ACCESS EXPIRED"
            return

        self.is_scanning = True
        self.root.ids.scan_btn.disabled = True
        self.root.ids.scan_btn.text = "SCANNING..."
        self.root.ids.results_list.clear_widgets()

        try:
            vol_mult = float(self.root.ids.vol_input.text or 0.0)
            if vol_mult < 0:
                vol_mult = 0.0
        except ValueError:
            vol_mult = 0.0

        nifty_gate = self.root.ids.nifty_switch.active

        threading.Thread(
            target=self.run_screener,
            args=(self.y_range, self.y_interval, vol_mult, nifty_gate),
            daemon=True,
        ).start()

    @mainthread
    def update_nifty_banner(self, text, bg_color):
        self.root.ids.nifty_label.text = text
        self.root.ids.nifty_banner.md_bg_color = bg_color

    @mainthread
    def update_status(self, text):
        self.root.ids.status_label.text = text

    @mainthread
    def add_result_card(self, symbol, time_str, price, ema_tag, vol_ratio, setup_text, is_buy):
        icon_name = "arrow-up-bold-circle" if is_buy else "arrow-down-bold-circle"
        icon_color = (0.1, 0.85, 0.3, 1) if is_buy else (0.95, 0.25, 0.25, 1)

        item = ThreeLineAvatarIconListItem(
            text=f"{symbol} | Rs.{price:.1f} ({time_str})",
            secondary_text=setup_text,
            tertiary_text=f"EMA: {ema_tag} | Vol: {vol_ratio:.1f}x",
        )
        icon = IconLeftWidget(icon=icon_name, theme_icon_color="Custom", icon_color=icon_color)
        item.add_widget(icon)
        self.root.ids.results_list.add_widget(item)

    @mainthread
    def finish_scan(self, summary_text):
        self.is_scanning = False
        self.root.ids.scan_btn.disabled = False
        self.root.ids.scan_btn.text = "RUN SCREENER"
        self.root.ids.status_label.text = summary_text

    def fetch_chart_json(self, session, symbol, y_range, y_interval):
        for base in YAHOO_CHART_BASES:
            url = f"{base}/{symbol}"
            try:
                resp = session.get(
                    url,
                    params={"range": y_range, "interval": y_interval},
                    timeout=10,
                )
                if resp.status_code == 200:
                    return resp.json()
            except requests.RequestException as exc:
                print(f"[Fetch error {symbol} @ {base}]: {exc}")
                continue
        return None

    def _extract_closed_bars(self, payload, y_interval):
        results = (payload or {}).get("chart", {}).get("result") or []
        if not results:
            return []
        timestamps = results[0].get("timestamp") or []
        quote = (results[0].get("indicators", {}).get("quote") or [{}])[0]
        bars = [
            (ts, h, l, c, v)
            for ts, h, l, c, v in zip(
                timestamps,
                quote.get("high") or [],
                quote.get("low") or [],
                quote.get("close") or [],
                quote.get("volume") or [],
            )
            if None not in (ts, h, l, c, v)
        ]
        if y_interval in ("1m", "5m") and len(bars) > 26:
            bars = bars[:-1]
        return bars

    def run_screener(self, y_range, y_interval, vol_multiplier, nifty_gate):
        session = requests.Session()
        session.headers.update({
            "User-Agent": (
                "Mozilla/5.0 (Windows NT 10.0; Win64; x64) "
                "AppleWebKit/537.36 (KHTML, like Gecko) "
                "Chrome/124.0.0.0 Safari/537.36"
            ),
            "Accept": "application/json,text/plain,*/*",
        })

        nifty_regime = "UNKNOWN"
        nifty_pct_chg = 0.0
        try:
            n_payload = self.fetch_chart_json(session, "%5ENSEI", "6mo", "1d")
            n_bars = self._extract_closed_bars(n_payload, "1d")
            n_closes = [b[3] for b in n_bars]

            if len(n_closes) >= 35:
                n_cur, n_prev = n_closes[-1], n_closes[-2]
                if y_interval in ("1m", "5m"):
                    ni_payload = self.fetch_chart_json(session, "%5ENSEI", "5d", y_interval)
                    ni_bars = self._extract_closed_bars(ni_payload, y_interval)
                    if len(ni_bars) >= 2:
                        nifty_pct_chg = compute_intraday_pct_change(
                            [b[0] for b in ni_bars], [b[3] for b in ni_bars]
                        )
                    else:
                        nifty_pct_chg = ((n_cur - n_prev) / n_prev) * 100 if n_prev else 0.0
                else:
                    nifty_pct_chg = ((n_cur - n_prev) / n_prev) * 100 if n_prev else 0.0

                n_ema20 = calculate_ema(n_closes, 20)[-1]
                n_macd, n_sig, n_hist = calculate_macd(n_closes)
                n_rsi = calculate_rsi(n_closes, 14)[-1]

                stretch_pct = ((n_cur - n_ema20) / n_ema20) * 100 if n_ema20 else 0.0
                macd_sell = (
                    n_macd[-1] is not None
                    and n_sig[-1] is not None
                    and (n_macd[-1] < n_sig[-1])
                )
                recent_hist = [x for x in n_hist[-3:] if x is not None]
                macd_fading = (
                    len(recent_hist) == 3
                    and (recent_hist[2] < recent_hist[1])
                    and (recent_hist[1] < recent_hist[0])
                )

                if macd_sell or (n_ema20 is not None and n_cur < n_ema20):
                    nifty_regime = "RED"
                    self.update_nifty_banner(
                        f"NIFTY RED: {n_cur:.1f} ({nifty_pct_chg:+.2f}%) | RSI {n_rsi:.1f}",
                        (0.65, 0.1, 0.1, 1),
                    )
                elif (n_rsi is not None and n_rsi > 68) or stretch_pct > 3.5 or macd_fading:
                    nifty_regime = "YELLOW"
                    self.update_nifty_banner(
                        f"NIFTY YELLOW: {n_cur:.1f} ({nifty_pct_chg:+.2f}%) | RSI {n_rsi:.1f}",
                        (0.65, 0.5, 0.0, 1),
                    )
                else:
                    nifty_regime = "GREEN"
                    self.update_nifty_banner(
                        f"NIFTY GREEN: {n_cur:.1f} ({nifty_pct_chg:+.2f}%) | RSI {n_rsi:.1f}",
                        (0.1, 0.5, 0.2, 1),
                    )
            else:
                self.update_nifty_banner(
                    "Nifty 50 Gate: Insufficient data (Neutral)", (0.25, 0.25, 0.25, 1)
                )
        except Exception as exc:
            print(f"[Nifty gate error]: {exc}")
            self.update_nifty_banner(
                "Nifty 50 Gate: Unavailable (Neutral)", (0.25, 0.25, 0.25, 1)
            )

        total = len(SYMBOLS)
        buy_count, sell_count, errors = 0, 0, 0
        last_err_msg = ""
        start_time = time.time()

        for idx, sym in enumerate(SYMBOLS, 1):
            short_sym = sym.replace(".NS", "")
            self.update_status(f"Scanning [{idx}/{total}] {short_sym}...")

            try:
                payload = self.fetch_chart_json(session, sym, y_range, y_interval)
                if not payload:
                    errors += 1
                    last_err_msg = f"No response for {short_sym}"
                    continue

                valid_data = self._extract_closed_bars(payload, y_interval)
                if len(valid_data) < 35:
                    continue

                times, highs, lows, prices, vols = zip(*valid_data)
                last_idx = len(prices) - 1
                sig_time = format_signal_time(times[last_idx], y_interval)

                lookback = min(20, len(vols) - 1)
                avg_vol = sum(vols[-1 - lookback : -1]) / lookback
                vol_ratio = (vols[last_idx] / avg_vol) if avg_vol > 0 else 0.0
                if vol_multiplier > 0 and vol_ratio < vol_multiplier:
                    continue

                ema10 = calculate_ema(prices, 10)
                ema30 = calculate_ema(prices, 30)
                _, bb_mid, _ = calculate_bollinger_bands(prices, 20, 2.0)
                plus_di, minus_di = calculate_dmi(highs, lows, prices, 14)

                cur_p = prices[last_idx]
                prev_p = prices[last_idx - 1]
                cur_e10 = ema10[last_idx]
                cur_e30 = ema30[last_idx]

                if None in (cur_e10, cur_e30, bb_mid[last_idx], plus_di[last_idx], minus_di[last_idx]):
                    continue

                # EMA context/warning tag (informational, not blocking pure BB cross)
                above_10 = cur_p > cur_e10
                above_30 = cur_p > cur_e30
                if above_10 and above_30:
                    ema_tag = "WARN/OK: >10 & >30 EMA"
                elif above_10 or above_30:
                    ema_tag = "WARN: >10 or >30 EMA"
                else:
                    ema_tag = "WARN: <10 & <30 EMA"

                if y_interval in ("1m", "5m"):
                    stock_pct_chg = compute_intraday_pct_change(times, prices)
                else:
                    stock_pct_chg = ((cur_p - prev_p) / prev_p) * 100 if prev_p else 0.0

                rs_diff = stock_pct_chg - nifty_pct_chg
                allow_buy = True
                if nifty_gate:
                    if nifty_regime == "UNKNOWN":
                        allow_buy = vol_ratio >= max(vol_multiplier, 1.8)
                    elif nifty_regime == "YELLOW" and (vol_ratio < max(vol_multiplier, 1.8) or rs_diff < 1.0):
                        allow_buy = False
                    elif nifty_regime == "RED" and (vol_ratio < max(vol_multiplier, 2.2) or rs_diff < 2.5):
                        allow_buy = False

                # Current candle BB Middle Cross
                cur_bb_up = _bb_mid_cross_up_at(prices, bb_mid, last_idx)
                cur_bb_dn = _bb_mid_cross_dn_at(prices, bb_mid, last_idx)

                # Current candle DI Cross
                cur_di_up = _di_cross_up_at(plus_di, minus_di, last_idx)
                cur_di_dn = _di_cross_dn_at(plus_di, minus_di, last_idx)

                # Prior 3 candles (idx - 3, idx - 2, idx - 1)
                prev3_indices = [i for i in (last_idx - 3, last_idx - 2, last_idx - 1) if i >= 1]
                prev3_di_up = any(_di_cross_up_at(plus_di, minus_di, i) for i in prev3_indices)
                prev3_di_dn = any(_di_cross_dn_at(plus_di, minus_di, i) for i in prev3_indices)
                prev3_bb_up = any(_bb_mid_cross_up_at(prices, bb_mid, i) for i in prev3_indices)
                prev3_bb_dn = any(_bb_mid_cross_dn_at(prices, bb_mid, i) for i in prev3_indices)

                if allow_buy and cur_bb_up:
                    if prev3_di_up:
                        setup_label = "BUY: BB Mid Cross + DI Up (<=3 bars)"
                    else:
                        setup_label = "BUY: BB Mid Cross + Vol Spike"
                    buy_count += 1
                    self.add_result_card(short_sym, sig_time, cur_p, ema_tag, vol_ratio, setup_label, True)

                elif allow_buy and cur_di_up and prev3_bb_up:
                    buy_count += 1
                    self.add_result_card(
                        short_sym, sig_time, cur_p, ema_tag, vol_ratio, "BUY: DI Cross + BB Mid Up (<=3 bars)", True
                    )

                elif cur_bb_dn:
                    if prev3_di_dn:
                        setup_label = "SELL: BB Mid Cross + DI Dn (<=3 bars)"
                    else:
                        setup_label = "SELL: BB Mid Cross + Vol Spike"
                    sell_count += 1
                    self.add_result_card(short_sym, sig_time, cur_p, ema_tag, vol_ratio, setup_label, False)

                elif cur_di_dn and prev3_bb_dn:
                    sell_count += 1
                    self.add_result_card(
                        short_sym, sig_time, cur_p, ema_tag, vol_ratio, "SELL: DI Cross + BB Mid Dn (<=3 bars)", False
                    )

                time.sleep(0.05)
            except Exception as exc:
                errors += 1
                last_err_msg = f"{short_sym}: {exc}"
                print(f"[Scan error {short_sym}]: {traceback.format_exc()}")

        elapsed = time.time() - start_time
        err_note = f" ({last_err_msg[:36]})" if errors and last_err_msg else ""
        self.finish_scan(
            f"Done in {elapsed:.1f}s | BUY: {buy_count} | SELL: {sell_count} | Err: {errors}{err_note}"
        )
