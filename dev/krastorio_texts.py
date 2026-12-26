"""Makes solarpunk/locale/*/krastorio.cfg: the second versions of texts for Krastorio 2 and Krastorio 2 Spaced Out.

    python dev/krastorio_texts.py      write the files

There is only K2's fertilizer then, and some numbers differ (solarpunk/prototypes/compat/krastorio.lua). Each of these texts is
our own one with that picture or those numbers changed, so it is made from it here and never edited by hand.
After changing one of the texts it is made of, run this again: `dev/check.py locale` tells when it is needed.

Translated by Claude, as all our texts, and reread.
"""
import re
from pathlib import Path

LOCALE = Path(__file__).resolve().parent.parent / "solarpunk" / "locale"

# Texts that show our fertilizer, by their key in [tips-and-tricks-item-description].
FERTILIZER = ("solarpunk-gardens-in-bloom", "solarpunk-greening-the-desert")
OURS, THEIRS = "[img=item/solarpunk-fertilizer]", "[img=item/kr-fertilizer]"

# For each language the names: the steel wind turbine and its remains. Then the wind by planet: a turbine, the wind pole, the
# weather vane.
WORDS = {
    "cs": {
        "names": ("Ocelová větrná turbína", "Zbytky ocelové větrné turbíny"),
        "winds": ("Vítr se na planetách liší: na Glebě vyrobí __1__ % toho, co na Nauvisu, na Fulgoře __2__ %, na Vulcanu __3__ %.",
                  "Vítr se na planetách liší: na Glebě vyrobí __1__ % toho, co na Nauvisu, na Fulgoře __2__ %, na Aquilu __3__ %, na Vulcanu __4__ %.",
                  "Vítr se na planetách liší: na Glebě dosáhne nejvýše __1__, na Fulgoře __2__ a na Vulcanu __3__."),
    },
    "de": {
        "names": ("Stahl-Windturbine", "Stahl-Windturbinen-Überreste"),
        "winds": ("Der Wind ist je nach Planet verschieden: Verglichen mit Nauvis erzeugt sie auf Gleba __1__ %, auf Fulgora __2__ %, auf Vulcanus __3__ %.",
                  "Der Wind ist je nach Planet verschieden: Verglichen mit Nauvis erzeugt er auf Gleba __1__ %, auf Fulgora __2__ %, auf Aquilo __3__ %, auf Vulcanus __4__ %.",
                  "Der Wind ist je nach Planet verschieden: Auf Gleba erreicht er höchstens __1__, auf Fulgora __2__, auf Vulcanus __3__."),
    },
    "en": {
        "names": ("Steel wind turbine", "Steel wind turbine remnants"),
        "winds": ("The wind differs by planet: on Gleba it makes __1__% of what it makes on Nauvis, on Fulgora __2__%, on Vulcanus __3__%.",
                  "The wind differs by planet: on Gleba it makes __1__% of what it makes on Nauvis, on Fulgora __2__%, on Aquilo __3__%, on Vulcanus __4__%.",
                  "The wind differs by planet: it reaches at most __1__ on Gleba, __2__ on Fulgora and __3__ on Vulcanus."),
    },
    "es-ES": {
        "names": ("Turbina eólica de acero", "Restos de turbina eólica de acero"),
        "winds": ("El viento varía según el planeta: en Gleba genera el __1__ % de lo que genera en Nauvis, en Fulgora el __2__ % y en Vulcano el __3__ %.",
                  "El viento varía según el planeta: en Gleba genera el __1__ % de lo que genera en Nauvis, en Fulgora el __2__ %, en Aquilo el __3__ % y en Vulcano el __4__ %.",
                  "El viento varía según el planeta: llega como máximo a __1__ en Gleba, a __2__ en Fulgora y a __3__ en Vulcano."),
    },
    "fr": {
        "names": ("Éolienne en acier", "Restes d'éolienne en acier"),
        "winds": ("Le vent varie selon la planète : par rapport à Nauvis, elle produit __1__ % sur Gléba, __2__ % sur Fulgora et __3__ % sur Vulcanus.",
                  "Le vent varie selon la planète : par rapport à Nauvis, il produit __1__ % sur Gléba, __2__ % sur Fulgora, __3__ % sur Aquilo et __4__ % sur Vulcanus.",
                  "Le vent varie selon la planète : il atteint au plus __1__ sur Gléba, __2__ sur Fulgora et __3__ sur Vulcanus."),
    },
    "it": {
        "names": ("Turbina eolica in acciaio", "Detriti di turbina eolica in acciaio"),
        "winds": ("Il vento cambia da pianeta a pianeta: su Gleba produce il __1__% di quanto produce su Nauvis, su Fulgora il __2__%, su Vulcanus il __3__%.",
                  "Il vento cambia da pianeta a pianeta: su Gleba produce il __1__% di quanto produce su Nauvis, su Fulgora il __2__%, su Aquilo il __3__%, su Vulcanus il __4__%.",
                  "Il vento cambia da pianeta a pianeta: arriva al massimo a __1__ su Gleba, a __2__ su Fulgora e a __3__ su Vulcanus."),
    },
    "ja": {
        "names": ("鋼鉄製風力タービン", "鋼鉄製風力タービンの残骸"),
        "winds": ("風の強さは惑星によって異なります。発電量はグレバではナウヴィスの__1__%、フルゴラでは__2__%、ヴルカヌスでは__3__%です。",
                  "風の強さは惑星によって異なります。発電量はグレバではナウヴィスの__1__%、フルゴラでは__2__%、アクィロでは__3__%、ヴルカヌスでは__4__%です。",
                  "風の強さは惑星によって異なり、グレバでは最大__1__、フルゴラでは最大__2__、ヴルカヌスでは最大__3__です。"),
    },
    "ko": {
        "names": ("강철 풍력 터빈", "강철 풍력 터빈 잔해"),
        "winds": ("바람의 세기는 행성마다 다릅니다. 글레바에서는 나우비스 발전량의 __1__%, 풀고라에서는 __2__%, 불카누스에서는 __3__%를 생산합니다.",
                  "바람의 세기는 행성마다 다릅니다. 글레바에서는 나우비스 발전량의 __1__%, 풀고라에서는 __2__%, 아퀼로에서는 __3__%, 불카누스에서는 __4__%를 생산합니다.",
                  "바람의 세기는 행성마다 달라서 글레바에서는 최대 __1__, 풀고라에서는 최대 __2__, 불카누스에서는 최대 __3__입니다."),
    },
    "pl": {
        "names": ("Stalowa turbina wiatrowa", "Szczątki stalowej turbiny wiatrowej"),
        "winds": ("Wiatr zależy od planety: na Glebie turbina daje __1__% tego, co na Nauvis, na Fulgorze __2__%, a na Wulkanusie __3__%.",
                  "Wiatr zależy od planety: na Glebie słup daje __1__% tego, co na Nauvis, na Fulgorze __2__%, na Akwilo __3__%, a na Wulkanusie __4__%.",
                  "Wiatr zależy od planety: na Glebie osiąga najwyżej __1__, na Fulgorze __2__, a na Wulkanusie __3__."),
    },
    "pt-BR": {
        "names": ("Turbina eólica de aço", "Destroços de turbina eólica de aço"),
        "winds": ("O vento varia conforme o planeta: em Gleba ela gera __1__% do que gera em Nauvis, em Fulgora __2__% e em Vulcanus __3__%.",
                  "O vento varia conforme o planeta: em Gleba ele gera __1__% do que gera em Nauvis, em Fulgora __2__%, em Áquilo __3__% e em Vulcanus __4__%.",
                  "O vento varia conforme o planeta: chega no máximo a __1__ em Gleba, a __2__ em Fulgora e a __3__ em Vulcanus."),
    },
    "ru": {
        "names": ("Стальной ветрогенератор", "Остатки стального ветрогенератора"),
        "winds": ("Сила ветра зависит от планеты: на Глебе вырабатывается __1__ % от выработки на Наувисе, на Фульгоре — __2__ %, на Вулкане — __3__ %.",
                  "Сила ветра зависит от планеты: на Глебе вырабатывается __1__ % от выработки на Наувисе, на Фульгоре — __2__ %, на Аквило — __3__ %, на Вулкане — __4__ %.",
                  "Сила ветра зависит от планеты: на Глебе она не превышает __1__, на Фульгоре — __2__, на Вулкане — __3__."),
    },
    "tr": {
        "names": ("Çelik rüzgar türbini", "Çelik rüzgar türbini kalıntıları"),
        "winds": ("Rüzgar gezegene göre değişir: Nauvis'teki üretiminin Gleba'da %__1__, Fulgora'da %__2__, Vulcanus'ta %__3__ kadarını yapar.",
                  "Rüzgar gezegene göre değişir: Nauvis'teki üretiminin Gleba'da %__1__, Fulgora'da %__2__, Aquilo'da %__3__, Vulcanus'ta %__4__ kadarını yapar.",
                  "Rüzgar gezegene göre değişir: Gleba'da en fazla __1__, Fulgora'da en fazla __2__, Vulcanus'ta en fazla __3__ olur."),
    },
    "uk": {
        "names": ("Сталева вітрова турбіна", "Уламки сталевої вітрової турбіни"),
        "winds": ("Вітер залежить від планети: на Ґлебі турбіна дає __1__% від того, що на Наувісі, на Фульґорі __2__%, на Вулканусі __3__%.",
                  "Вітер залежить від планети: на Ґлебі опора дає __1__% від того, що на Наувісі, на Фульґорі __2__%, на Аквіло __3__%, на Вулканусі __4__%.",
                  "Вітер залежить від планети: на Ґлебі він сягає щонайбільше __1__, на Фульґорі __2__, а на Вулканусі __3__."),
    },
    "zh-CN": {
        "names": ("钢制风力发电机", "钢制风力发电机残骸"),
        "winds": ("风力因星球而异：在句芒星上发电量为新地星的 __1__%，在雷神星上为 __2__%，在祝融星上为 __3__%。",
                  "风力因星球而异：在句芒星上发电量为新地星的 __1__%，在雷神星上为 __2__%，在玄冥星上为 __3__%，在祝融星上为 __4__%。",
                  "风力因星球而异：在句芒星上最高为 __1__，在雷神星上最高为 __2__，在祝融星上最高为 __3__。"),
    },
    "zh-TW": {
        "names": ("鋼製風力發電機", "鋼製風力發電機殘骸"),
        "winds": ("風力因星球而異：在葛萊芭星的發電量是諾維斯星的 __1__%，在弗戈拉星是 __2__%，在武卡努斯星是 __3__%。",
                  "風力因星球而異：在葛萊芭星的發電量是諾維斯星的 __1__%，在弗戈拉星是 __2__%，在阿魁洛星是 __3__%，在武卡努斯星是 __4__%。",
                  "風力因星球而異：在葛萊芭星最高 __1__，在弗戈拉星最高 __2__，在武卡努斯星最高 __3__。"),
    },
}


def texts(folder):
    """{(section, key): text} of one language, without the file this makes."""
    found = {}
    for path in folder.glob("*.cfg"):
        if path.name == "krastorio.cfg": continue
        section = ""
        for line in path.read_text(encoding="utf8").splitlines():
            if line.startswith("["): section = line.strip("[] ")
            elif "=" in line and not line.startswith((";", "#")):
                key, text = line.split("=", 1)
                found[section, key] = text
    return found


def once(pattern, new, text):
    """The text with the one place that fits changed. A text that was reworded may fit no more, or twice."""
    changed, count = re.subn(pattern, new, text)
    if count != 1: raise ValueError(f"{pattern!r} fits {count} times in: {text}")
    return changed


def make(folder):
    """What krastorio.cfg of one language has to hold."""
    base, words = texts(folder), WORDS[folder.name]
    comma = "," if re.search(r"8,3", base["entity-description", "solarpunk-restoration-port"]) else "."
    made = {}

    def add(section, key, text): made.setdefault(section, []).append((key, text))

    for key in FERTILIZER:
        text = base["tips-and-tricks-item-description", key]
        if OURS not in text: raise ValueError(f"{folder.name} {key} doesn't show the fertilizer")
        add("tips-and-tricks-item-description", key + "-krastorio", text.replace(OURS, THEIRS))

    # Numbers: wood of a cut, the charging post's megawatts, and the steam of the sun boiler (the last three numbers of its text
    # that are 10, 20 and 2) and of the thruster.
    alone = r"(?<![\d.,]){}(?![\d.,]*\d)".format
    add("entity-description", "solarpunk-daisugi-grove-krastorio", once(alone(2), "16", base["entity-description", "solarpunk-daisugi-grove"]))
    power = r"(?<!\d)1(?= ?(?:MW|МВт))"
    add("entity-description", "solarpunk-charging-post-krastorio", once(power, f"2{comma}25", base["entity-description", "solarpunk-charging-post"]))
    add("tips-and-tricks-item-description", "solarpunk-charging-trains-krastorio",
        once(power, f"2{comma}25", base["tips-and-tricks-item-description", "solarpunk-charging-trains"]))
    add("entity-description", "solarpunk-sun-boiler-krastorio",
        once(r"^(.*)" + alone(10) + r"(.*?)" + alone(20) + r"(.*?)" + alone(2) + r"(.*)$", rf"\g<1>6{comma}7\g<2>13\g<3>1{comma}3\g<4>",
             base["entity-description", "solarpunk-sun-boiler"]))
    add("entity-description", "solarpunk-steam-thruster-krastorio", once(alone(20), "13", base["entity-description", "solarpunk-steam-thruster"]))

    turbine, remains = words["names"]
    for tier in ("", "2"):
        add("entity-name", "solarpunk-steel-wind-turbine" + (tier and "-" + tier), turbine + (tier and ("" if folder.name == "ja" else " ") + tier))
        add("entity-name", "solarpunk-steel-wind-turbine" + (tier and "-" + tier) + "-remnants", remains_of(folder.name, remains, tier))
    for key, text in zip(("turbine", "pole", "vane"), words["winds"]): add("solarpunk", f"wind-by-planet-{key}-krastorio", text)

    lines = ["; Made by dev/krastorio_texts.py from the other files here. Don't edit this one."]
    for section, rows in made.items():
        lines += ["", f"[{section}]"] if len(lines) > 1 else [f"[{section}]"]
        lines += [f"{key}={text}" for key, text in rows]
    return "\n".join(lines) + "\n"


def remains_of(language, remains, tier):
    """The remains of the second tier: where the number goes differs."""
    if not tier: return remains
    if language == "en": return "Steel wind turbine 2 remnants"
    if language == "de": return "Überreste von Stahl-Windturbine 2"
    for word in ("の残骸", " 잔해", " kalıntıları", "残骸", "殘骸"):
        if remains.endswith(word): return remains[:-len(word)] + ("2" if language == "ja" else " 2") + (" " if language.startswith("zh") else "") + word
    return remains + " 2"


def main():
    for folder in sorted(LOCALE.iterdir()):
        with open(folder / "krastorio.cfg", "w", encoding="utf8", newline="\n") as file: file.write(make(folder))
    print("written for", len(WORDS), "languages")


if __name__ == "__main__":
    main()
