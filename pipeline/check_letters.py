"""Validate Undelivered's letter pack.

Every letter is a 4x4 grouping puzzle. The rule that matters most: there must be exactly
ONE way to split the 16 cards into the 4 groups. Each card can go to its own group, plus
any group named for it in "alsoFits" (the near-misses a fair player could argue for).
The checker counts every legal split with a small exact-cover search; anything but 1 fails.

Also checked: shape (4 groups x 4 unique cards), ids, tiers, near-miss limits
(none in chapter 1's first five letters, at most two per letter), ink blots, text lengths.

usage:
  python pipeline/check_letters.py            # validate Undelivered/Resources/letters.json
  python pipeline/check_letters.py --selftest # prove the checker rejects broken letters
  python pipeline/check_letters.py FILE
"""
import copy
import json
import re
import sys
from itertools import groupby
from pathlib import Path

PACK = Path(__file__).resolve().parent.parent / "Undelivered" / "Resources" / "letters.json"
CARD_RE = re.compile(r"^[A-Z][A-Z' -]*[A-Z]$")
MAX_LINE = 110
MAX_SENTENCES = 2
MAX_NEAR_MISSES = 2
NO_NEAR_MISS_BEFORE = (1, 6)  # (chapter, number): letters before chapter 1, letter 6 stay clean


def count_splits(letter):
    """Number of ways to give every card one group so each group ends with exactly 4."""
    groups = [g["id"] for g in letter["groups"]]
    own = {c: g["id"] for g in letter["groups"] for c in g["cards"]}
    also = letter.get("alsoFits", {})
    options = {c: [own[c]] + [x for x in also.get(c, []) if x != own[c]] for c in own}
    # Most constrained cards first keeps the search tiny.
    cards = sorted(options, key=lambda c: len(options[c]))
    room = {g: 4 for g in groups}
    found = 0

    def place(i):
        nonlocal found
        if found > 1:
            return
        if i == len(cards):
            found += 1
            return
        for g in options[cards[i]]:
            if room[g]:
                room[g] -= 1
                place(i + 1)
                room[g] += 1

    place(0)
    return found


def sentences(text):
    return len([s for s in re.split(r"(?<=[.!?])\s+", text.strip()) if s])


def check_letter(letter):
    errors = []
    lid = letter.get("id", "?")
    for key in ("id", "chapter", "number", "from", "to", "date", "greeting", "closing", "delivery", "groups"):
        if key not in letter:
            errors.append(f"{lid}: missing '{key}'")
    if errors:
        return errors

    groups = letter["groups"]
    if len(groups) != 4:
        errors.append(f"{lid}: {len(groups)} groups, need 4")
    gids = [g["id"] for g in groups]
    if len(set(gids)) != len(gids):
        errors.append(f"{lid}: duplicate group ids")
    all_cards = []
    for g in groups:
        if len(g["cards"]) != 4:
            errors.append(f"{lid}/{g['id']}: {len(g['cards'])} cards, need 4")
        if g.get("tier") not in (1, 2, 3, 4):
            errors.append(f"{lid}/{g['id']}: tier must be 1-4")
        if not g.get("title"):
            errors.append(f"{lid}/{g['id']}: empty title")
        line = g.get("line", "")
        if not line or len(line) > MAX_LINE or sentences(line) > MAX_SENTENCES:
            errors.append(f"{lid}/{g['id']}: line must be 1-{MAX_SENTENCES} sentences, <= {MAX_LINE} chars")
        for c in g["cards"]:
            if not CARD_RE.match(c):
                errors.append(f"{lid}/{g['id']}: card '{c}' must be capital letters")
        all_cards += g["cards"]
    dupes = sorted({c for c in all_cards if all_cards.count(c) > 1})
    if dupes:
        errors.append(f"{lid}: cards used twice: {', '.join(dupes)}")
    if errors:
        return errors

    also = letter.get("alsoFits", {})
    for card, targets in also.items():
        if card not in all_cards:
            errors.append(f"{lid}: alsoFits card '{card}' is not on the board")
        for t in targets:
            if t not in gids:
                errors.append(f"{lid}: alsoFits '{card}' -> unknown group '{t}'")
    if len(also) > MAX_NEAR_MISSES:
        errors.append(f"{lid}: {len(also)} near-miss cards, at most {MAX_NEAR_MISSES}")
    if also and (letter["chapter"], letter["number"]) < NO_NEAR_MISS_BEFORE:
        errors.append(f"{lid}: no near-miss cards before chapter 1, letter 6")

    own = {c: g["id"] for g in groups for c in g["cards"]}
    for blot in letter.get("blots", []):
        card, mask = blot.get("card"), blot.get("mask", "")
        if card not in own:
            errors.append(f"{lid}: blot on unknown card '{card}'")
            continue
        if len(mask) != len(card) or "_" not in mask or any(m not in ("_", c) for m, c in zip(mask, card)):
            errors.append(f"{lid}: blot mask '{mask}' does not fit '{card}'")
        if blot.get("clearedBy") not in gids or blot.get("clearedBy") == own[card]:
            errors.append(f"{lid}: blot on '{card}' must be cleared by another group")
    if errors:
        return errors

    splits = count_splits(letter)
    if splits != 1:
        errors.append(f"{lid}: {splits if splits < 2 else '2+'} valid splits, need exactly 1")
    return errors


def check_pack(pack):
    errors = []
    letters = pack.get("letters", [])
    ids = [l.get("id") for l in letters]
    if len(set(ids)) != len(ids):
        errors.append("duplicate letter ids")
    keys = [(l.get("chapter", 0), l.get("number", 0)) for l in letters]
    if keys != sorted(keys) or len(set(keys)) != len(keys):
        errors.append("letters must be in (chapter, number) order without repeats")
    for letter in letters:
        errors += check_letter(letter)
    return errors


def selftest(pack):
    """Each broken copy must fail; the real pack must pass."""
    letters = pack["letters"]
    by_id = {l["id"]: l for l in letters}
    base = by_id["c1-06"]  # has near-misses: BRIDGE, GREEN
    with_blots = next(l for l in letters if l.get("blots"))
    cases = []

    # GREEN and NAVY can swap places: GREEN in "blues", NAVY as NAVYHOUSE -> a second split.
    ambiguous = copy.deepcopy(base)
    ambiguous["alsoFits"] = {"GREEN": ["blues"], "NAVY": ["house"]}
    cases.append(("two splits", ambiguous))

    dup = copy.deepcopy(base)
    dup["groups"][0]["cards"][0] = "SNAP"
    cases.append(("card used twice", dup))

    early = copy.deepcopy(by_id["c1-01"])
    early["alsoFits"] = {"GULL": ["fish"]}
    cases.append(("near-miss in letter 1", early))

    bad_blot = copy.deepcopy(with_blots)
    blot = bad_blot["blots"][0]
    blot["clearedBy"] = next(g["id"] for g in bad_blot["groups"] if blot["card"] in g["cards"])
    cases.append(("blot cleared by its own group", bad_blot))

    long_line = copy.deepcopy(base)
    long_line["groups"][0]["line"] = "One. Two. Three."
    cases.append(("three sentences", long_line))

    failed = []
    for name, letter in cases:
        if not check_letter(letter):
            failed.append(name)
    real = check_pack(pack)
    if failed or real:
        for name in failed:
            print(f"selftest: '{name}' was NOT rejected")
        for e in real:
            print(f"selftest: real pack error: {e}")
        return 1
    print(f"selftest ok: {len(cases)} broken letters rejected, real pack passes")
    return 0


def main(argv):
    path = PACK
    args = [a for a in argv if not a.startswith("--")]
    if args:
        path = Path(args[0])
    pack = json.loads(path.read_text(encoding="utf-8"))
    if "--selftest" in argv:
        return selftest(pack)
    errors = check_pack(pack)
    letters = pack.get("letters", [])
    if errors:
        for e in errors:
            print("ERROR", e)
        print(f"{len(errors)} error(s) in {len(letters)} letters")
        return 1
    near = sum(len(l.get("alsoFits", {})) for l in letters)
    by_chapter = {k: len(list(v)) for k, v in groupby(letters, key=lambda l: l["chapter"])}
    print(f"ok: {len(letters)} letters {by_chapter}, {len(letters) * 4} groups, "
          f"{near} near-miss cards, every letter has exactly one split")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
