"""Fake IADE students CSV for the table-view work (N1), Notion-export shaped.

Run: uv run --no-project python tool/gen_fake_students.py > test/fixtures/students_fake.csv
All people are invented; seed is fixed so the file is reproducible.
"""

import csv
import random
import sys
from datetime import date, timedelta

rng = random.Random(48)
FIRST = "João Maria Ana Pedro Inês Tiago Beatriz Rui Sofia Miguel Leonor Gonçalo Mariana Duarte Catarina André Matilde Francisco Carolina Tomás Joana Diogo Íris Martim Lúcia".split()
LAST = "Silva Santos Ferreira Pereira Oliveira Costa Rodrigues Martins Jesus Sousa Fernandes Gonçalves Gomes Lopes Marques Alves Almeida Ribeiro Pinto Carvalho Teixeira Moreira Correia Mendes Nunes Conceição".split()
COURSES = ["Design", "Photography", "Marketing", "Game Design", "Fashion Design", "Communication"]
TAGS = ["scholarship", "erasmus", "working-student", "athlete", "delegate", "special-needs"]
ADVISORS = [f"Prof. {f} {l}" for f, l in [("Helena", "Barbosa"), ("Carlos", "Duarte"), ("Marta", "Vieira"), ("Paulo", "Rocha"), ("Rita", "Cardoso"), ("Nuno", "Faria")]]
NOTES = [
    "Asked for extra time in the final exam, approved by the coordinator.",
    'Uses the nickname "Kiko", please keep it in class lists.',
    "Moved from Porto campus; equivalences for 3 courses, pending 1.",
    "Erasmus in Milan, spring term.\nReturns in July; grades arrive late.",
    "Portfolio review: strong typography, weak layout grids, needs\n- more sketches\n- a printed version",
]
TODAY = date(2026, 11, 30)


def notion_date(d):
    return f"{d.day} {d:%B %Y}" if d else ""


def notion_relation(name):
    slug = name.replace(".", "").replace(" ", "-")
    return f"{name} (https://www.notion.so/{slug}-{rng.getrandbits(128):032x}?pvs=21)"


rows = []
numbers = set()
for i in range(300):
    entry = rng.choice([2021, 2022, 2023, 2024, 2025, 2026])
    number = f"{entry}{rng.randrange(10000):04d}"
    while number in numbers:
        number = f"{entry}{rng.randrange(10000):04d}"
    numbers.add(number)
    first_day = date(entry, 9, 15) + timedelta(days=rng.randrange(20))
    status = rng.choices(["Active", "Graduated", "Suspended"], [6, 3, 1])[0]
    if entry <= 2022:
        status = rng.choice(["Graduated", "Graduated", "Suspended"])
    last_day = None
    if status == "Graduated":
        last_day = date(entry + 3, 7, 1) + timedelta(days=rng.randrange(25))
    elif status == "Suspended":
        last_day = first_day + timedelta(days=rng.randrange(60, 500))
    tags = rng.sample(TAGS, rng.choices([0, 1, 2, 3], [5, 3, 2, 1])[0])
    year = min(3, (TODAY.year - entry) + (1 if TODAY.month >= 9 else 0)) or 1
    note = rng.choice(NOTES) if rng.random() < 0.2 else ""
    if i == 7:
        note = ("Long history, kept to test very long cells. " * 60).strip()
    rows.append({
        "First name": rng.choice(FIRST),
        "Last name": f"{rng.choice(LAST)} {rng.choice(LAST)}",
        "Student number": number,
        "Email": f"{number}@fakeiad.pt",
        "Birth date": notion_date(date(entry - 18, 1, 1) + timedelta(days=rng.randrange(3 * 365))),
        "First instruction day": notion_date(first_day),
        "Last instruction day": notion_date(last_day),
        "Course": rng.choice(COURSES),
        "Year": str(year),
        "Status": status,
        "Tags": ", ".join(tags),
        "Scholarship holder": "Yes" if "scholarship" in tags else "No",
        "Average grade": "" if entry == 2026 else f"{rng.uniform(10, 19.5):.1f}",
        "Advisor": notion_relation(rng.choice(ADVISORS)) if rng.random() < 0.7 else "",
        "Notes": note,
    })
# Same name twice with different numbers, so search shows both.
rows[12]["First name"], rows[12]["Last name"] = rows[3]["First name"], rows[3]["Last name"]

writer = csv.DictWriter(sys.stdout, fieldnames=list(rows[0]), lineterminator="\n")
writer.writeheader()
writer.writerows(rows)
