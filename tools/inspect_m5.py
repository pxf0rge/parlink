# -*- coding: utf-8 -*-
"""Inspect Module 5 (ملاقات) screenshots to locate and extract all assets."""
from pathlib import Path
from PIL import Image
import numpy as np

SHOTS_DIR = Path(r"C:\Parlink\tools\_m5_shots")
WORK_DIR = Path(r"C:\Parlink\tools\_m5_crops")
WORK_DIR.mkdir(parents=True, exist_ok=True)

shots = {
    "shot_1_reschedule": "shot_1.png",      # درخواست تغییر زمان ملاقات
    "shot_2_cancel": "shot_2.png",          # درخواست لغو ملاقات
    "shot_3_confirmed": "shot_3.png",       # درخواست ملاقات ثبت شد
    "shot_4_my_list": "shot_4.png",         # لیست ملاقات های من
    "shot_5_step1": "shot_5.png",           # مرحله 1 درخواست ملاقات
    "shot_6_step2": "shot_6.png",           # مرحله 2 درخواست ملاقات
    "shot_7_online": "shot_7.png",          # ملاقات آنلاین
    "shot_8_phone": "shot_8.png",           # ملاقات تلفنی
    "shot_9_in_person": "shot_9.png",       # نوبت ملاقات (حضوری)
    "shot_10_proposal": "shot_10.png",      # پیشنهاد زمان نماینده
}

print("Loaded screenshots map.")
