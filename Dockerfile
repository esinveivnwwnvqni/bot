# ============================================================
#  ربات دانلود ویدیو/موزیک — ایمیج سبک برای Railway / هر سرور داکری
#  ffmpeg داخل ایمیج نصب می‌شود (هم ffmpeg هم ffprobe)
# ============================================================
FROM python:3.12-slim

# این خط فقط برای شکستن کش بیلد است تا هر بار از نو ساخته شود و خطای واقعی
# بیلدِ bgutil (که قبلاً silent شکست می‌خورد) در لاگ بیاید.
ARG CACHEBUST=1

ENV PYTHONUNBUFFERED=1 \
    PYTHONDONTWRITEBYTECODE=1 \
    PIP_NO_CACHE_DIR=1 \
    PIP_DISABLE_PIP_VERSION_CHECK=1

# ffmpeg: تبدیل صدا/برش | Deno: JS-runtime yt-dlp | node/git: سرور PO-Token برای یوتیوب روی آی‌پی دیتاسنتر
RUN apt-get update && apt-get install -y --no-install-recommends \
        ffmpeg \
        ca-certificates \
        curl \
        unzip \
        nodejs \
        npm \
        git \
    && curl -fsSL -o /tmp/deno.zip \
        https://github.com/denoland/deno/releases/latest/download/deno-x86_64-unknown-linux-gnu.zip \
    && unzip -q /tmp/deno.zip -d /usr/local/bin \
    && chmod +x /usr/local/bin/deno \
    && rm -rf /tmp/deno.zip /var/lib/apt/lists/* \
    && deno --version

# سرور PO-Token (bgutil) — توکن‌های معتبر وب برای yt-dlp تولید می‌کند تا دیوار
# «Sign in to confirm you're not a bot» روی آی‌پی دیتاسنتر عبور شود.
# اگر build شکست بخورد، ادامه می‌دهیم ولی دلیلش را در لاگ بیلد می‌نویسیم
# تا در Deploy Logs دیده شود و بشود برطرف کرد.
RUN (git clone --depth=1 https://github.com/Brainicism/bgutil-ytdlp-pot-provider.git /opt/pot \
        && cd /opt/pot/server \
        && npm install --no-audit --no-fund \
        && npm run build) > /tmp/pot-build.log 2>&1 \
    || (echo "----- pot-provider build failed: -----" && cat /tmp/pot-build.log)

WORKDIR /app

COPY requirements.txt .
RUN pip install -r requirements.txt

COPY bot.py .env.example README.md start.sh ./
RUN chmod +x start.sh

# مسیر داده‌ها: در Railway یک Volume روی همین /data مونت کن
# تا دیتابیس (bot.db) بعد از هر ری‌دیپلوی از دست نرود.
ENV DB_PATH=/data/bot.db \
    DOWNLOAD_DIR=/data/downloads
RUN mkdir -p /data/downloads

CMD ["/bin/sh", "/app/start.sh"]
