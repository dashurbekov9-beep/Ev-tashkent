import asyncio
import os
from datetime import date, timedelta
from aiogram import Bot, Dispatcher, F
from aiogram.filters import Command
from aiogram.types import Message
from dotenv import load_dotenv
from sqlalchemy import create_engine, text

load_dotenv()

BOT_TOKEN = os.getenv("TELEGRAM_BOT_TOKEN", "")
ADMIN_IDS = {
    int(x.strip())
    for x in os.getenv("TELEGRAM_ADMIN_IDS", "").split(",")
    if x.strip().isdigit()
}
DATABASE_URL = os.getenv(
    "DATABASE_URL",
    "postgresql+psycopg://postgres:postgres@localhost:5432/ev_tashkent",
)

engine = create_engine(DATABASE_URL, pool_pre_ping=True)
dp = Dispatcher()


def is_admin(message: Message) -> bool:
    return bool(message.from_user and message.from_user.id in ADMIN_IDS)


def fetch_metrics() -> dict:
    today = date.today()
    with engine.connect() as conn:
        dau = conn.execute(
            text("SELECT COUNT(DISTINCT user_id) FROM analytics_activity WHERE activity_date = :d"),
            {"d": today},
        ).scalar() or 0
        mau = conn.execute(
            text("SELECT COUNT(DISTINCT user_id) FROM analytics_activity WHERE activity_date >= :d"),
            {"d": today - timedelta(days=30)},
        ).scalar() or 0
        yau = conn.execute(
            text("SELECT COUNT(DISTINCT user_id) FROM analytics_activity WHERE activity_date >= :d"),
            {"d": today - timedelta(days=365)},
        ).scalar() or 0
        users = conn.execute(
            text("SELECT COUNT(id) FROM users WHERE deleted_at IS NULL")
        ).scalar() or 0
        stations = conn.execute(
            text("SELECT COUNT(id) FROM stations WHERE deleted_at IS NULL")
        ).scalar() or 0
        verified = conn.execute(
            text("SELECT COUNT(id) FROM stations WHERE deleted_at IS NULL AND verification_status = 'verified'")
        ).scalar() or 0
        open_reports = conn.execute(
            text("SELECT COUNT(id) FROM reports WHERE status = 'open'")
        ).scalar() or 0
    return {
        "dau": dau,
        "mau": mau,
        "yau": yau,
        "users": users,
        "stations": stations,
        "verified": verified,
        "open_reports": open_reports,
    }


@dp.message(~F.func(is_admin))
async def reject_unauthorized(message: Message):
    await message.answer("Access denied. This bot is restricted to authorized EV TASHKENT administrators.")


@dp.message(Command("start"))
async def cmd_start(message: Message):
    await message.answer(
        "EV TASHKENT Admin Bot ready.\nUse /help to see available commands."
    )


@dp.message(Command("help"))
async def cmd_help(message: Message):
    await message.answer(
        "Available commands:\n"
        "/stats - All 4 approved analytics metrics\n"
        "/daily - Daily Active Users (DAU)\n"
        "/monthly - Monthly Active Users (MAU)\n"
        "/yearly - Yearly Active Users (YAU)\n"
        "/users - Total Registered Users\n"
        "/stations - Station management summary\n"
        "/help - Show this help"
    )


@dp.message(Command("stats"))
async def cmd_stats(message: Message):
    m = fetch_metrics()
    await message.answer(
        f"EV TASHKENT Analytics:\n"
        f"DAU: {m['dau']}\n"
        f"MAU: {m['mau']}\n"
        f"YAU: {m['yau']}\n"
        f"Total Registered Users: {m['users']}"
    )


@dp.message(Command("daily"))
async def cmd_daily(message: Message):
    m = fetch_metrics()
    await message.answer(f"DAU (Daily Active Users): {m['dau']}")


@dp.message(Command("monthly"))
async def cmd_monthly(message: Message):
    m = fetch_metrics()
    await message.answer(f"MAU (Monthly Active Users): {m['mau']}")


@dp.message(Command("yearly"))
async def cmd_yearly(message: Message):
    m = fetch_metrics()
    await message.answer(f"YAU (Yearly Active Users): {m['yau']}")


@dp.message(Command("users"))
async def cmd_users(message: Message):
    m = fetch_metrics()
    await message.answer(f"Total Registered Users: {m['users']}")


@dp.message(Command("stations"))
async def cmd_stations(message: Message):
    m = fetch_metrics()
    await message.answer(
        f"Stations summary:\n"
        f"Total active stations: {m['stations']}\n"
        f"Verified stations: {m['verified']}\n"
        f"Open user reports: {m['open_reports']}"
    )


async def main():
    if not BOT_TOKEN:
        raise RuntimeError("Set TELEGRAM_BOT_TOKEN in .env first!")
    bot = Bot(token=BOT_TOKEN)
    await dp.start_polling(bot)


if __name__ == "__main__":
    asyncio.run(main())
