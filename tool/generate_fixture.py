"""Generates assets/fixtures/household.json: 30 days of hourly mock data.

Seeded, so the fixture is reproducible. Run from the repo root:
    python3 tool/generate_fixture.py
"""

import json
import math
import random
from datetime import date, timedelta
from pathlib import Path

SEED = 7
START = date(2026, 6, 1)
DAYS = 30
PV_PEAK_KW = 5.6  # ~8 kWp system at realistic peak output

# Sunshine per day (0 = overcast, 1 = clear sky). The last days are fixed so
# that "yesterday" (29 June) is a clear day with negative midday prices.
FIXED_SUNSHINE = {date(2026, 6, 29): 0.97, date(2026, 6, 30): 0.8}


def sunshine_for(day, rng):
    if day in FIXED_SUNSHINE:
        return FIXED_SUNSHINE[day]
    return rng.choice([0.3, 0.45, 0.6, 0.75, 0.85, 0.9, 0.95, 1.0])


def solar_shape(hour):
    """Relative PV output for the hour starting at `hour` (daylight 5:00–21:00)."""
    x = (hour + 0.5 - 5) / 16
    return math.sin(math.pi * x) ** 1.5 if 0 < x < 1 else 0.0


def consumption(hour, weekend, rng):
    load = 0.35
    if 6 <= hour <= 8:
        load += 0.5
    if 12 <= hour <= 13:
        load += 0.3 + (0.3 if weekend else 0.0)
    if 17 <= hour <= 21:
        load += 0.9
    return load * rng.uniform(0.85, 1.2)


def spot_price(hour, sunshine, weekend, rng):
    if hour < 6:
        base = 0.08
    elif hour < 10:
        base = 0.12
    elif hour < 17:
        base = 0.09
    elif hour < 22:
        base = 0.17
    else:
        base = 0.10
    # Midday solar surplus pushes prices down, below zero on clear weekends.
    dip_depth = 0.15 if weekend else 0.11
    midday = math.sin(math.pi * (hour + 0.5 - 9) / 8) if 9 <= hour < 17 else 0.0
    return base - sunshine * dip_depth * midday + rng.uniform(-0.01, 0.01)


def main():
    rng = random.Random(SEED)
    readings = []
    for offset in range(DAYS):
        day = START + timedelta(days=offset)
        weekend = day.weekday() >= 5
        sunshine = sunshine_for(day, rng)
        for hour in range(24):
            pv = round(PV_PEAK_KW * solar_shape(hour) * sunshine * rng.uniform(0.9, 1.05), 3)
            load = round(consumption(hour, weekend, rng), 3)
            readings.append({
                "hour": f"{day.isoformat()}T{hour:02d}:00",
                "productionKwh": pv,
                "consumptionKwh": load,
                "exportKwh": round(max(0.0, pv - load), 3),
                "priceEurPerKwh": round(spot_price(hour, sunshine, weekend, rng), 3),
            })

    fixture = {
        "household": {
            "id": "hh-1001",
            "ownerUserId": "user-1001",
            "displayName": "Demo household",
        },
        "readings": readings,
    }
    out = Path(__file__).resolve().parent.parent / "assets" / "fixtures" / "household.json"
    out.write_text(json.dumps(fixture, indent=1) + "\n")
    print(f"Wrote {len(readings)} readings to {out}")


if __name__ == "__main__":
    main()
