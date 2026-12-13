"""Generates assets/mock/transactions.json: 1,000 seeded activity records.

Run from the repo root:  python3 tool/generate_transactions.py
The seed is fixed, so the file comes out the same every time.

What it guarantees (checked at the end, the script fails otherwise):
  * exactly 1,000 records, newest first, spread over two years
  * the newest four match the designs (Mum today, Riverside College
    processing yesterday, +£500 on 5 Dec, Tafadzwa failed on 2 Dec)
  * replaying the records oldest to newest never takes the balance below
    zero and ends exactly on the seeded wallet balance, £1,248.50
  * money is whole pence and cents, never floats; receive = send x rate,
    rounded half up to the cent
"""

import json
import random
from datetime import date, datetime, timedelta, timezone
from decimal import ROUND_HALF_UP, Decimal
from pathlib import Path
from zoneinfo import ZoneInfo

SEED = 2026
TOTAL_RECORDS = 1000
FEE = 199  # £1.99, flat
END_BALANCE = 124850  # £1,248.50, the seeded wallet
TODAY = date(2026, 12, 13)
GENERATED_AT = datetime(2026, 12, 13, 9, 30, tzinfo=timezone.utc)
START = date(2024, 12, 14)  # two years back
LONDON = ZoneInfo("Europe/London")
UNAMBIGUOUS = "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"  # no O, 0, I or 1

RECIPIENTS = {
    "mum": {
        "id": "rcp_rudo_moyo",
        "name": "Rudo Moyo",
        "nickname": "Mum",
        "kind": "person",
        "payoutMethod": "mobileWallet",
        "accountLast4": "0912",
    },
    "school": {
        "id": "rcp_riverside_college",
        "name": "Riverside College",
        "kind": "school",
        "payoutMethod": "bank",
        "institution": "Highveld Bank",
        "accountLast4": "5508",
    },
    "tafadzwa": {
        "id": "rcp_tafadzwa_moyo",
        "name": "Tafadzwa Moyo",
        "kind": "person",
        "payoutMethod": "bank",
        "institution": "Highveld Bank",
        "accountLast4": "2231",
    },
    "nyasha": {
        "id": "rcp_nyasha_chikore",
        "name": "Nyasha Chikore",
        "kind": "person",
        "payoutMethod": "cashPickup",
        "city": "Harare",
    },
    "tatenda": {
        "id": "rcp_tatenda_ncube",
        "name": "Tatenda Ncube",
        "kind": "person",
        "payoutMethod": "mobileWallet",
        "accountLast4": "7781",
    },
    "takunda": {
        "id": "rcp_takunda_chari",
        "name": "Takunda Chari",
        "kind": "person",
        "payoutMethod": "cashPickup",
        "city": "Mutare",
    },
}

FAILURES = {
    "bank": [
        ("accountNotFound", "Highveld Bank couldn’t match the account number."),
        ("partnerUnavailable", "The bank was unavailable, so we stopped the transfer."),
    ],
    "school": [
        ("accountNotFound", "The school’s bank couldn’t match the account number."),
    ],
    "mobileWallet": [
        ("walletNotRegistered", "That mobile number doesn’t have a wallet."),
        ("walletLimitReached", "The wallet reached its monthly limit."),
    ],
    "cashPickup": [
        ("agentUnavailable", "The pickup agent couldn’t pay out, so we stopped the transfer."),
    ],
}
TOP_UP_DECLINED = ("cardDeclined", "Your bank declined the payment.")

rng = random.Random(SEED)
used_codes: set[str] = set()


def code(length: int) -> str:
    while True:
        value = "".join(rng.choice(UNAMBIGUOUS) for _ in range(length))
        if value not in used_codes:
            used_codes.add(value)
            return value


def new_id() -> str:
    return "txn_" + code(10)


def new_reference() -> str:
    raw = code(8)
    return f"RWZ-{raw[:4]}-{raw[4:]}"


def iso(moment: datetime) -> str:
    return moment.astimezone(timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ")


def london(day: date, hour: int, minute: int, second: int = 0) -> datetime:
    """A UK wall-clock time; stored as UTC, so BST shifts by an hour."""
    return datetime(day.year, day.month, day.day, hour, minute, second, tzinfo=LONDON)


def random_time(day: date) -> datetime:
    hour = rng.choices(range(7, 23), weights=[2, 4, 3, 2, 3, 4, 3, 2, 3, 4, 5, 6, 6, 5, 4, 2])[0]
    return london(day, hour, rng.randrange(60), rng.randrange(60))


def days_between(first: date, last: date):
    day = first
    while day <= last:
        yield day
        day += timedelta(days=1)


# --- Exchange rate: a daily walk that lands on today's 1.2684 -----------------

all_days = list(days_between(START - timedelta(days=5), TODAY))
walk = [1.2500]
for _ in all_days[1:]:
    step = rng.gauss(0, 0.0022) + (1.265 - walk[-1]) * 0.01
    walk.append(min(1.315, max(1.218, walk[-1] + step)))
correction = 1.2684 - walk[-1]
RATE = {}
for index, day in enumerate(all_days):
    value = walk[index] + correction * index / (len(all_days) - 1)
    RATE[day] = Decimal(f"{value:.4f}")
RATE[TODAY] = RATE[TODAY - timedelta(days=1)] = Decimal("1.2684")


def receive_cents(send_pence: int, rate: Decimal) -> int:
    return int((Decimal(send_pence) * rate).quantize(Decimal("1"), rounding=ROUND_HALF_UP))


# --- Transfers ----------------------------------------------------------------


def transfer(who: str, when: datetime, send_pounds, note: str | None = None) -> dict:
    send = int(round(Decimal(str(send_pounds)) * 100))
    return {"kind": "transfer", "who": who, "at": when, "send": send, "note": note}


def plan_transfers(cutoff: date) -> list[dict]:
    """Who Tendai sends to, and how often, up to the end of November 2026."""
    plan = []
    for day in days_between(START, cutoff):
        month_day = day.day
        # Mum: about £150 around payday, more at Christmas, and small extras.
        if month_day == 26:
            amount = 250 if day.month == 12 else rng.choice([150, 150, 150, 120, 200])
            plan.append(transfer("mum", london(day, rng.randint(18, 21), rng.randrange(60)), amount))
        if rng.random() < 0.28:
            plan.append(transfer("mum", random_time(day), rng.choice([20, 25, 30, 40, 50, 60]),
                                 rng.choice([None, None, None, "Groceries", "Medicine", "ZESA tokens"])))
        # Tatenda: small, frequent sends.
        if rng.random() < 0.30:
            plan.append(transfer("tatenda", random_time(day), rng.choice([10, 10, 15, 20, 20, 25, 30, 40, 50])))
        # Tafadzwa: pocket money and transport.
        if rng.random() < 0.23:
            plan.append(transfer("tafadzwa", random_time(day), rng.choice([20, 25, 30, 40, 50, 60, 80]),
                                 rng.choice([None, None, "Transport", "Pocket money", "Books"])))
        # Nyasha: cash pickup in Harare.
        if rng.random() < 0.20:
            plan.append(transfer("nyasha", random_time(day), rng.choice([30, 40, 50, 60, 80, 100])))
        # Takunda: added as a recipient in June 2025.
        if day >= date(2025, 6, 9) and rng.random() < 0.26:
            plan.append(transfer("takunda", random_time(day), rng.choice([20, 30, 40, 50, 75, 100])))

    # School fees: three terms a year, sometimes in two instalments.
    for year, form in ((2025, 3), (2026, 4)):
        for month, first_day in ((1, 6), (4, 24), (8, 25)):
            day = date(year, month, first_day + rng.randrange(4))
            total = Decimal(rng.randrange(36000, 46000)) / 100
            note = f"School fees for Tafadzwa Moyo, Form {form}"
            if rng.random() < 0.4:
                half = (total / 2).quantize(Decimal("0.01"))
                plan.append(transfer("school", random_time(day), half, note))
                plan.append(transfer("school", random_time(day + timedelta(days=rng.randint(10, 20))),
                                     total - half, note))
            else:
                plan.append(transfer("school", random_time(day), total, note))
    return plan


def december_tail() -> list[dict]:
    """The newest four records, exactly as the Activity and Home designs show them."""
    return [
        dict(transfer("tafadzwa", london(date(2026, 12, 2), 19, 25, 11), 80),
             fail=FAILURES["bank"][0]),
        {"kind": "topUp", "at": london(date(2026, 12, 5), 11, 3, 40), "amount": 50000,
         "card": ("visa", "4417")},
        dict(transfer("school", london(date(2026, 12, 12), 16, 40, 22), 220,
                      "School fees for Tafadzwa Moyo, Form 4"), processing=True),
        transfer("mum", london(TODAY, 9, 12, 4), 150),
    ]


def card_on(day: date) -> tuple[str, str]:
    # The Mastercard was replaced by the Visa in March 2025.
    return ("mastercard", "8023") if day < date(2025, 3, 18) else ("visa", "4417")


# --- Balance: walk backwards from today's £1,248.50, adding top-ups -----------


def build(plan: list[dict]) -> list[dict]:
    walk_rng = random.Random(SEED + 1)
    records = sorted(plan + december_tail(), key=lambda r: r["at"], reverse=True)
    out: list[dict] = []
    balance = END_BALANCE  # the balance after the newest record
    threshold = walk_rng.randrange(30000, 80000)
    for index, record in enumerate(records):
        out.append(record)
        older = records[index + 1] if index + 1 < len(records) else None
        if record["kind"] == "topUp":
            balance -= record["amount"]
        elif record.get("fail"):
            # Debited, then refunded within hours: no net change, but the
            # money had to be there at the time. Shrink it to fit, or let it
            # succeed if even £10 wouldn't fit.
            if balance < record["send"] + FEE:
                record["send"] = max(1000, (balance - FEE) // 500 * 500)
                if balance < record["send"] + FEE:
                    record["fail"] = None
                    balance += record["send"] + FEE
        else:
            balance += record["send"] + FEE
        # `balance` is now what she had just before this record.
        in_generated_zone = record["at"].date() < date(2026, 12, 1) or record is records[-1]
        if older is not None and in_generated_zone and balance > threshold:
            keep = walk_rng.randrange(0, min(15000, balance - 10000) + 1)
            amount = (balance - keep) // 5000 * 5000
            if amount >= 10000:
                gap = (record["at"] - older["at"]).total_seconds()
                at = older["at"] + timedelta(seconds=walk_rng.uniform(0.2, 0.9) * gap)
                out.append({"kind": "topUp", "at": at, "amount": amount, "card": card_on(at.date())})
                balance -= amount
                threshold = walk_rng.randrange(30000, 80000)

    # Before everything, the account was empty: the first record is a top-up.
    # Nudge the first school-fees payment so that opening top-up is a round
    # amount (shifting one older debit only changes balances before it).
    first_school = min((r for r in out if r.get("who") == "school" and not r.get("fail")),
                       key=lambda r: r["at"])
    nudge = (5000 - balance % 5000) % 5000
    if balance + nudge < 10000:
        nudge += 5000
    first_school["send"] += nudge
    balance += nudge
    first = min(out, key=lambda r: r["at"])
    opening_at = first["at"] - timedelta(hours=walk_rng.randint(20, 60))
    out.append({"kind": "topUp", "at": opening_at, "amount": balance, "card": card_on(opening_at.date())})
    return out


def add_declined_top_ups(records: list[dict], count: int) -> list[dict]:
    """A few declined card payments, each retried a few minutes later."""
    decline_rng = random.Random(SEED + 2)
    candidates = [r for r in records if r["kind"] == "topUp" and r["at"].date() < date(2026, 11, 1)]
    extra = []
    for top_up in decline_rng.sample(candidates, count):
        extra.append({"kind": "topUp", "at": top_up["at"] - timedelta(minutes=decline_rng.randint(2, 9)),
                      "amount": top_up["amount"], "card": top_up["card"], "fail": TOP_UP_DECLINED})
    return records + extra


# --- Fit to exactly 1,000 records --------------------------------------------

DECLINED_TOP_UPS = 6
plan = plan_transfers(date(2026, 11, 30))

# About 3% of transfers fail and are refunded. Decided before the balance
# walk, because a refunded transfer doesn't move the balance.
fail_rng = random.Random(SEED + 3)
for planned in plan:
    if fail_rng.random() < 0.03:
        method = "school" if planned["who"] == "school" else RECIPIENTS[planned["who"]]["payoutMethod"]
        planned["fail"] = fail_rng.choice(FAILURES[method])
for _ in range(50):
    records = build([dict(r) for r in plan])
    surplus = len(records) + DECLINED_TOP_UPS - TOTAL_RECORDS
    if surplus == 0:
        break
    removable = [r for r in plan if r["who"] != "school" and r["note"] is None
                 and not r.get("fail")]
    if surplus > 0:
        for victim in rng.sample(removable, min(surplus, len(removable))):
            plan.remove(victim)
    else:
        for _ in range(-surplus):
            day = START + timedelta(days=rng.randrange((date(2026, 11, 30) - START).days))
            who = rng.choice(["tatenda", "mum", "tafadzwa", "nyasha"])
            plan.append(transfer(who, random_time(day), rng.choice([10, 15, 20, 25, 30])))
else:
    raise SystemExit("couldn't reach exactly 1,000 records")

records = add_declined_top_ups(records, DECLINED_TOP_UPS)

# --- Events: the status timeline the detail page draws ----------------------


def events_for(record: dict, recipient: dict) -> tuple[list[dict], str | None]:
    ev_rng = random.Random(record["at"].timestamp())
    at = record["at"]
    method = recipient["payoutMethod"]
    events = [{"type": "paymentReceived", "at": iso(at)},
              {"type": "converted", "at": iso(at + timedelta(seconds=ev_rng.randint(5, 50)))}]
    if method == "cashPickup":
        handed = at + timedelta(minutes=ev_rng.randint(2, 10))
        events.append({"type": "readyToCollect", "at": iso(handed)})
    else:
        handed = at + timedelta(minutes=ev_rng.randint(1, 5))
        events.append({"type": "sentToPartner", "at": iso(handed)})

    if record.get("processing"):
        return events, iso(london(record["at"].date() + timedelta(days=1), 12, 0))
    if record.get("fail"):
        failed_at = handed + timedelta(minutes=ev_rng.randint(3, 240))
        events.append({"type": "failed", "at": iso(failed_at)})
        events.append({"type": "refunded", "at": iso(failed_at + timedelta(minutes=ev_rng.randint(1, 45)))})
        return events, None
    if method == "mobileWallet":
        paid = handed + timedelta(minutes=ev_rng.randint(1, 4))
    elif method == "bank":
        paid = handed + timedelta(hours=ev_rng.uniform(2, 20))
    else:
        paid = handed + timedelta(hours=ev_rng.uniform(2, 96))
    events.append({"type": "paidOut", "at": iso(paid)})
    return events, None


# --- Write ---------------------------------------------------------------------

records.sort(key=lambda r: r["at"], reverse=True)
items = []
for record in records:
    base = {"id": new_id(), "type": record["kind"]}
    failed = bool(record.get("fail"))
    base["status"] = "failed" if failed else ("processing" if record.get("processing") else "completed")
    base["createdAt"] = iso(record["at"])
    base["reference"] = new_reference()
    if record["kind"] == "topUp":
        brand, last4 = record["card"]
        base.update({"amountPence": record["amount"], "card": {"brand": brand, "last4": last4}})
    else:
        recipient = RECIPIENTS[record["who"]]
        rate = RATE[record["at"].astimezone(LONDON).date()]
        events, expected = events_for(record, recipient)
        base.update({
            "recipient": recipient,
            "sendPence": record["send"],
            "feePence": FEE,
            "totalPence": record["send"] + FEE,
            "rate": str(rate),
            "receiveCents": receive_cents(record["send"], rate),
        })
        if record.get("note"):
            base["note"] = record["note"]
        base["events"] = events
        if expected:
            base["expectedBy"] = expected
    if failed:
        failure_code, message = record["fail"]
        base["failure"] = {"code": failure_code, "message": message}
    items.append(base)

# --- Checks ----------------------------------------------------------------------

assert len(items) == TOTAL_RECORDS, len(items)
assert len({i["id"] for i in items}) == TOTAL_RECORDS
assert len({i["reference"] for i in items}) == TOTAL_RECORDS
oldest = datetime.fromisoformat(items[-1]["createdAt"].replace("Z", "+00:00"))
assert oldest.date() >= START - timedelta(days=3), oldest
balance = 0
for item in reversed(items):
    if item["status"] == "failed":
        if item["type"] == "transfer":
            assert balance >= item["totalPence"], ("failed one didn't fit", item["createdAt"])
        continue
    if item["type"] == "topUp":
        balance += item["amountPence"]
    else:
        assert balance >= item["totalPence"], ("overdrawn", item["createdAt"], balance)
        balance -= item["totalPence"]
assert balance == END_BALANCE, balance
for item in items:
    times = [e["at"] for e in item.get("events", [])]
    assert times == sorted(times), ("events out of order", item["reference"])
    assert all(t <= iso(GENERATED_AT) for t in times), ("event in the future", item["reference"])
    assert times[:1] in ([], [item["createdAt"]])
head = items[:4]
assert [h.get("recipient", {}).get("name") for h in head] == ["Rudo Moyo", "Riverside College", None, "Tafadzwa Moyo"]
assert head[0]["receiveCents"] == 19026 and head[1]["receiveCents"] == 27905
assert head[1]["status"] == "processing" and head[3]["status"] == "failed"

out = Path("assets/mock/transactions.json")
out.parent.mkdir(parents=True, exist_ok=True)
lines = [json.dumps(item, ensure_ascii=False, separators=(",", ":")) for item in items]
out.write_text(
    "{\n"
    f'"generatedAt":"{iso(GENERATED_AT)}",\n'
    '"transactions":[\n' + ",\n".join(lines) + "\n]\n}\n",
    encoding="utf-8",
)

transfers = [i for i in items if i["type"] == "transfer"]
print(f"{out}: {len(items)} records, {out.stat().st_size // 1024} KB")
print(f"  transfers {len(transfers)}, top-ups {len(items) - len(transfers)}, "
      f"failed {sum(i['status'] == 'failed' for i in items)}, "
      f"processing {sum(i['status'] == 'processing' for i in items)}")
print(f"  {items[-1]['createdAt']} to {items[0]['createdAt']}, ends on £{balance / 100:,.2f}")
