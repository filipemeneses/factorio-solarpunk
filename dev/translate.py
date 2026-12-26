"""Translate the mod's English locale files with Gemini.

    python dev/translate.py              fill in lines missing from every language
    python dev/translate.py de fr        only these languages
    python dev/translate.py de --redo    translate again from scratch, dropping hand edits

Lines already translated are kept, so hand corrections survive a re-run. After changing an
English line, delete its translations and run this again. Reads the key from GEMINI_API_KEY.
"""
import argparse
import json
import os
import re
import sys
import time
import urllib.error
import urllib.request
from collections import Counter
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

LOCALE = Path(__file__).resolve().parent.parent / "solarpunk" / "locale"
FACTORIO = Path(os.environ.get("FACTORIO_DATA", "D:/SteamLibrary/steamapps/common/Factorio/data"))
LANGUAGES = {
    "de": "German", "fr": "French", "es-ES": "Spanish (Spain)", "pt-BR": "Brazilian Portuguese",
    "ru": "Russian", "zh-CN": "Simplified Chinese", "ja": "Japanese", "ko": "Korean", "pl": "Polish",
}
KEEP_ENGLISH = {("mod-name", "solarpunk")}

# Lines of the game's own locale, sent as a glossary and as a sample of its tone.
GLOSSARY = [("entity-name", k) for k in (
    "medium-electric-pole", "big-electric-pole", "small-lamp", "solar-panel", "stone-furnace",
    "electric-furnace", "roboport", "construction-robot", "car", "steam-turbine", "locomotive", "train-stop",
    "medium-electric-pole-remnants", "solar-panel-remnants", "locomotive-remnants")]
GLOSSARY += [("item-name", k) for k in ("concrete", "refined-concrete", "battery", "speed-module")]
GLOSSARY += [("tile-name", k) for k in ("water", "grass-1", "dirt-1", "sand-1", "stone-path", "concrete")]
GLOSSARY += [("entity-description", k) for k in ("steam-turbine", "solar-panel", "roboport", "beacon")]
GLOSSARY += [("fluid-name", "petroleum-gas"), ("technology-name", "oil-processing"), ("recipe-name", "solid-fuel-from-petroleum-gas")]
GLOSSARY += [("space-location-name", "nauvis"), ("airborne-pollutant-name", "pollution"), ("item-description", "concrete")]

PROMPT = """Translate the interface text of a Factorio mod from English to {language}.

The mod, Solarpunk, adds green and solar buildings to the planet Nauvis: gardens, wind turbines,
sun-powered furnaces, drones that restore desert, a battery locomotive, biogas. The keys tell you where a line is shown:
*-name lines are short titles of items and buildings, *-description lines are their tooltips, and
the [solarpunk] section holds status labels. The three sun-* lines fill the placeholders of
tracker-status, so they must read correctly there.

Rules:
- Write what a native player would expect in the game: natural, plain and short, never word for word.
- Use the official {language} terms below, and address the player the way the game does.
- The same thing has the same name everywhere: in its item, entity, tile, technology and descriptions.
- Keep placeholders such as __1__ exactly, and every number. Write decimals and units the way
  {language} does.
- Keep the facts exact: do not add, drop or soften any.
- Factual notes: "remnants" are what is left of a destroyed building. "Mould" is a fungus,
  not moss, but "moulded plastic" is plastic shaped in a mould.
  The "whale-fin wind turbine" is named after its blades, shaped like a whale's fins. "Charge" (solarpunk-charge-value) is the energy stored in
  a battery fuel item. A "solar kiln" and "solar furnace" are two different smelting buildings.
  A "biogas digester" is the tank of a biogas plant where wood, fish and honey ferment. Its "drum" is the steel
  gas holder that floats and rises as gas collects. "Bag" is one item of fertilizer, thrown by hand.
  "Electric traction" is the railway term for driving a train by electric motors.
  A "beehive" is a beekeeper's wooden hive, not a wild nest. A "swarm" is a colony of bees looking for a home.
  "Foraging" is bees gathering nectar. "Beeswax" is one item, a block of wax. "Lure" is to attract, not to trap.
  The "timber boardwalk" is a wooden plank floor laid on land, the "timber pier" the same planks over
  water. Both are placed tile by tile. "Trim" is the dark beam along the edge.
  The "timber bench" is a garden bench to sit on, not a workbench.
- "Solarpunk" and "Vanilla+" stay as they are. "Space Age" is the expansion, by its official name.

Official terms in the game (English = {language}):
{glossary}

Return one JSON object with exactly the same keys as this one, and the translations as values:
{lines}"""


def read_cfg(path):
    """{(section, key): text}, in file order."""
    out, section = {}, ""
    if path.exists():
        for line in path.read_text(encoding="utf-8-sig").splitlines():
            if line.startswith("["):
                section = line.strip()[1:-1]
            elif "=" in line and not line.startswith((";", "#")):
                key, text = line.split("=", 1)
                out[section, key.strip()] = text
    return out


def write_cfg(path, english, texts):
    lines, section = [], None
    for section_key in english:
        if section_key in texts:
            if section_key[0] != section:
                lines += ([""] if lines else []) + [f"[{section_key[0]}]"]
                section = section_key[0]
            lines.append(f"{section_key[1]}={texts[section_key]}")
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text("\n".join(lines) + "\n", encoding="utf-8", newline="\n")


def glossary(language):
    en, other = (read_cfg(FACTORIO / f"base/locale/{code}/base.cfg") for code in ("en", language))
    pairs = [f"{en[k]} = {other[k]}" for k in GLOSSARY if k in en and k in other]
    if not pairs:
        sys.exit(f"No game text found in {FACTORIO}. Set FACTORIO_DATA to the game's data folder.")
    return "\n".join(dict.fromkeys(pairs))


def numbers(text):
    """The digits of each number, whatever its decimal mark; placeholders are checked apart."""
    return Counter(re.sub(r"[.,]", "", n) for n in re.findall(r"\d+(?:[.,]\d+)*", re.sub(r"__\d+__", "", text)))


def problems(source, result):
    found = [f"{k}: unexpected key" for k in result if k not in source]
    for key, english in source.items():
        text = result.get(key)
        if not isinstance(text, str) or not text.strip():
            found.append(f"{key}: missing")
        elif "\n" in text or text != text.strip():
            found.append(f"{key}: stray line break or space")
        elif Counter(re.findall(r"__\w+?__", english)) != Counter(re.findall(r"__\w+?__", text)):
            found.append(f"{key}: placeholders differ from the English")
        elif numbers(english) - numbers(text):
            found.append(f"{key}: lost the numbers {list(numbers(english) - numbers(text))}")
    return found


def ask(model, prompt):
    request = urllib.request.Request(
        f"https://generativelanguage.googleapis.com/v1beta/models/{model}:generateContent",
        data=json.dumps({
            "contents": [{"role": "user", "parts": [{"text": prompt}]}],
            "generationConfig": {"responseMimeType": "application/json"},
        }).encode(),
        headers={"Content-Type": "application/json", "x-goog-api-key": os.environ["GEMINI_API_KEY"]})
    for wait in (10, 30, 60, None):
        try:
            with urllib.request.urlopen(request, timeout=400) as response:
                parts = json.load(response)["candidates"][0]["content"]["parts"]
            return json.loads("".join(p.get("text", "") for p in parts if not p.get("thought")))
        except urllib.error.HTTPError as error:
            if error.code not in (429, 500, 502, 503, 504) or wait is None:
                raise RuntimeError(f"Gemini answered {error.code}: {error.read().decode()[:400]}")
        except (urllib.error.URLError, TimeoutError, ValueError, KeyError, TypeError):
            if wait is None:
                raise
        time.sleep(wait)


def translate(language, model, redo):
    files = {p.name: read_cfg(p) for p in sorted((LOCALE / "en").glob("*.cfg"))}
    done = {name: {} if redo else read_cfg(LOCALE / language / name) for name in files}
    source = {f"{s}.{k}": text for name, lines in files.items() for (s, k), text in lines.items()
              if (s, k) not in done[name] and (s, k) not in KEEP_ENGLISH}
    if source:
        prompt = PROMPT.format(language=LANGUAGES[language], glossary=glossary(language),
                               lines=json.dumps(source, ensure_ascii=False, indent=1))
        kept = {f"{s}.{k}": v for lines in done.values() for (s, k), v in lines.items()}
        if kept:
            prompt += "\n\nAlready translated; stay consistent with it:\n" + json.dumps(kept, ensure_ascii=False)
        complaint = ""
        for _ in range(3):
            result = ask(model, prompt + complaint)
            wrong = problems(source, result)
            if not wrong:
                break
            complaint = "\n\nYour last answer had these faults, avoid them:\n" + "\n".join(wrong)
        else:
            raise RuntimeError("still faulty after 3 tries:\n" + "\n".join(wrong))
    for name, lines in files.items():
        texts = {sk: lines[sk] if sk in KEEP_ENGLISH else done[name].get(sk) or result[f"{sk[0]}.{sk[1]}"]
                 for sk in lines}
        write_cfg(LOCALE / language / name, lines, texts)
    return len(source)


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("languages", nargs="*", help="default: all of " + " ".join(LANGUAGES))
    parser.add_argument("--redo", action="store_true", help="translate every line again")
    parser.add_argument("--model", default="gemini-pro-latest")
    args = parser.parse_args()
    unknown = set(args.languages) - set(LANGUAGES)
    if unknown:
        parser.error(f"add {', '.join(sorted(unknown))} to LANGUAGES first")
    if not os.environ.get("GEMINI_API_KEY"):
        sys.exit("Set GEMINI_API_KEY first.")

    failed = False
    with ThreadPoolExecutor(3) as pool:
        jobs = {l: pool.submit(translate, l, args.model, args.redo) for l in args.languages or LANGUAGES}
        for language, job in jobs.items():
            try:
                print(f"{language}: {job.result()} lines translated", flush=True)
            except Exception as error:  # one language failing should not lose the others
                failed = True
                print(f"{language}: FAILED, {error}", flush=True)
    sys.exit(failed)


if __name__ == "__main__":
    main()
