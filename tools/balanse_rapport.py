"""Oppsummerer utdata fra tools/balanse.gd.

python tools/balanse_rapport.py fil1.jsonl [fil2.jsonl ...]
"""
import collections
import json
import sys


def les(filer):
    for f in filer:
        with open(f, encoding="utf-8") as fil:
            for linje in fil:
                linje = linje.strip()
                if linje.startswith("{"):
                    yield json.loads(linje)


def main():
    runder = list(les(sys.argv[1:]))
    per = collections.defaultdict(list)
    for r in runder:
        per[r["strategi"]].append(r)
    print(f"{'strategi':22} {'n':>4} {'vinn%':>6} {'opprør':>7} {'mistil':>7} {'tapår':>6} {'maksuro':>8} {'mintil':>7} {'slum':>5} {'kr_igjen':>9} {'ubrukt':>7}")
    for navn, liste in per.items():
        n = len(liste)
        vinn = sum(r["slutt"] == "fullført" for r in liste)
        oppr = sum(r["slutt"] == "opprør" for r in liste)
        mist = sum(r["slutt"] == "mistillit" for r in liste)
        tap = [r["aar"] for r in liste if r["slutt"] != "fullført"]
        snitt = lambda k: sum(r[k] for r in liste) / n
        print(f"{navn:22} {n:4} {100*vinn/n:6.0f} {oppr:7} {mist:7} {(sum(tap)/len(tap) if tap else 0):6.0f} "
              f"{snitt('maks_uro'):8.1f} {snitt('min_tillit'):7.1f} {snitt('slum'):5.1f} {snitt('kroner_slutt'):9.0f} {snitt('snitt_ubrukt'):7.0f}")
    hendelser = collections.Counter()
    for r in runder:
        hendelser.update(r["hendelser"])
    print("\nHendelser totalt:", dict(hendelser))


if __name__ == "__main__":
    main()
