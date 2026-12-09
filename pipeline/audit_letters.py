"""Second pass over the letters: look for near-misses nobody declared.

check_letters.py proves each letter has one split *given* its declared near-misses
("alsoFits"). This script hunts for the ones a writer forgot, for the group kinds a
machine can test:

  pattern groups   ___CAKE, NIGHT___, ___ COLLAR ...  every other card on the board is
                   tried in the pattern against an English word list
  hidden words     "Hidden numbers/animals/colours/family/body parts": every other card
                   is scanned for the hidden words
  palindromes      every other card is tested

A hit that is not in alsoFits is printed as a warning for a person to judge: some are
real (HAIL -> HAILSTONE), some are noise (a rare dictionary word). Exit code 1 if any.

usage: python pipeline/audit_letters.py   (needs: pip install english-words)
"""
import json
import re
import sys
from pathlib import Path

PACK = Path(__file__).resolve().parent.parent / "Undelivered" / "Resources" / "letters.json"

HIDDEN = {
    "numbers": ["one", "two", "three", "four", "five", "six", "seven", "eight", "nine", "ten"],
    "animals": ["cow", "cat", "rat", "ant", "pig", "dog", "hen", "owl", "eel", "ape", "bee", "elk", "emu",
                "yak", "gnu", "bat", "ram", "ewe", "fox", "lamb", "mole", "mule", "toad", "wasp", "seal",
                "hare", "deer", "crow", "dove", "lion", "bear", "boar", "goat", "swan", "hog", "doe"],
    "colours": ["red", "tan", "teal", "plum", "amber", "lime", "rose", "pink", "gold", "grey", "gray",
                "blue", "jade", "rust", "navy", "aqua", "ruby", "mauve", "olive", "cyan", "ochre",
                "sage", "buff", "fawn", "puce", "lilac", "coral", "cream", "umber", "sepia"],
    "family": ["mum", "dad", "nan", "nana", "son", "sis", "bro", "pop", "pa", "ma", "aunt", "niece",
               "uncle", "gran", "kin"],
    "body": ["arm", "leg", "toe", "chin", "shin", "hip", "lip", "ear", "eye", "rib", "jaw", "hand",
             "foot", "knee", "heel", "neck", "back", "nose", "brow", "lung", "liver", "thumb", "palm",
             "wrist", "spine", "skull", "sole", "calf", "gum", "lid"],
}
HIDDEN_KEYS = {"number": "numbers", "animal": "animals", "colour": "colours", "color": "colours",
               "family": "family", "body": "body"}
SHORT_HIDDEN = {"pa", "ma"}  # too short to scan for; listed so they are not forgotten

# Hits a person has looked at and judged harmless: (letter id, card, group id) -> why.
REVIEWED = {
    ("c1-06", "MAST", "house"): "masthouse is an obscure dictionary word; no player will reach for it",
}


def load_words():
    try:
        from english_words import get_english_words_set
    except ImportError:
        sys.exit("pip install english-words")
    words = get_english_words_set(["web2", "gcide"], lower=True)
    return {w.replace("-", "").replace(" ", "") for w in words}


def pattern_of(title):
    """'___CAKE' -> ('', 'cake'); 'NIGHT___' -> ('night', ''); '___ COLLAR' -> ('', 'collar')."""
    m = re.fullmatch(r"\s*([A-Z ]*?)\s*_{2,}\s*([A-Z ]*?)\s*", title)
    if not m:
        return None
    return m.group(1).replace(" ", "").lower(), m.group(2).replace(" ", "").lower()


def hidden_list(title):
    t = title.lower()
    if not t.startswith("hidden"):
        return None
    for key, name in HIDDEN_KEYS.items():
        if key in t:
            return [w for w in HIDDEN[name] if w not in SHORT_HIDDEN]
    return None


def audit(letter, words, notes):
    warnings = []
    declared = letter.get("alsoFits", {})
    for group in letter["groups"]:
        others = [c for g in letter["groups"] if g is not group for c in g["cards"]]
        hits = []
        pat = pattern_of(group["title"])
        hidden = hidden_list(group["title"])
        if pat:
            pre, post = pat
            hits = [c for c in others if (pre + c.lower().replace(" ", "") + post) in words]
        elif hidden:
            hits = [c for c in others if any(h in c.lower() for h in hidden)]
        elif group["title"].lower().startswith("palindrome"):
            hits = [c for c in others if len(c) > 2 and c == c[::-1]]
        for card in hits:
            if group["id"] in declared.get(card, []) or (letter["id"], card, group["id"]) in REVIEWED:
                continue
            warnings.append(f"{letter['id']}: {card} also fits '{group['title']}' (not declared)")
        # Own cards: two-word phrases (FISH CAKE) are not in a single-word list, so this is a note.
        if pat:
            pre, post = pat
            for c in group["cards"]:
                if (pre + c.lower().replace(" ", "") + post) not in words:
                    notes.append(f"{letter['id']}: '{pre}{c.lower()}{post}' is not one word in the list; "
                                 f"fine if it is a two-word phrase")
        if hidden:
            for c in group["cards"]:
                if not any(h in c.lower() for h in hidden):
                    warnings.append(f"{letter['id']}: {c} hides nothing from the '{group['title']}' list")
    return warnings


def main():
    pack = json.loads(PACK.read_text(encoding="utf-8"))
    words = load_words()
    warnings, notes = [], []
    for letter in pack["letters"]:
        warnings += audit(letter, words, notes)
    for n in notes:
        print("note", n)
    for w in warnings:
        print("WARN", w)
    print(f"{len(warnings)} warning(s) in {len(pack['letters'])} letters")
    return 1 if warnings else 0


if __name__ == "__main__":
    sys.exit(main())
