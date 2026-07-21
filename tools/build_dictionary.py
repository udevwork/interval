"""
Сборка словаря для приложения interval.

  слова + уровень + часть речи — Oxford 3000/5000 by CEFR level (A1…C1),
      курируемые Oxford University Press списки для изучающих английский:
      без имён собственных, без веб-мусора, лемматизированные
  переводы + транскрипция — FreeDict eng-rus (Викисловарь, CC BY-SA 3.0)
  темы — семантические категории WordNet 3.1
  порядок — по уровню CEFR, внутри уровня по частотности разговорной речи

Часть речи из Oxford решает, какое значение брать: для «see v.» это «видеть»,
а не «диоцез»; для «water n.» — «вода», а не «поливать».
"""
import re, json, unicodedata, collections
import xml.etree.ElementTree as ET
import pypdf

TEI = '{http://www.tei-c.org/ns/1.0}'
NS = {'t': 'http://www.tei-c.org/ns/1.0'}
CYR_OK = re.compile(r'^[а-яё][а-яё\s\-]*$')
# Викисловарь хранит и огрызки вариантов произношения («/-ɑ/»), они не годятся.
IPA_OK = re.compile(r'^/[^-~/<>\[\]][^/<>\[\]]{2,30}/$')
BAD_SENSE = re.compile(
    r'\b(vulgar|slang|obsolete|archaic|dated|rare|offensive|derogatory|'
    r'pejorative|ethnic slur|dialectal|informal|humorous|poetic)\b', re.I)

# Викисловарь не сортирует значения по частоте: у «go» первым идёт компьютерное
# «перейти к файлу» с переводом «говорить». Отбрасывать значения с пометой
# области я пробовал — становится хуже: у spam, depression, neck, area, key
# и bridge помеченное значение как раз основное, и словарь получал «тушёнку»
# вместо «спама». Поэтому порядок значений остаётся викисловарным (лучший
# результат на контрольной выборке), а отдельные слова правятся руками.
#
# Сюда стоит дописывать всё, что попадётся в игре с неверным переводом.
PRIMARY = {
    'go': 'идти', 'head': 'голова', 'hand': 'рука', 'money': 'деньги',
    'house': 'дом', 'open': 'открывать', 'time': 'время', 'water': 'вода',
    'run': 'бежать', 'take': 'брать', 'give': 'давать', 'help': 'помогать',
    'speak': 'говорить', 'walk': 'ходить', 'drink': 'пить', 'buy': 'покупать',
    'make': 'делать', 'find': 'находить', 'close': 'закрывать', 'ask': 'спрашивать',
}

# Oxford помечает части речи так; знаменательные отображаем в теги FreeDict.
POS_MAP = {'n': 'n', 'v': 'v', 'adj': 'adj', 'adv': 'adv', 'number': 'n', 'exclam': None,
           'prep': None, 'pron': None, 'conj': None, 'det': None, 'article': None,
           'auxiliary': None, 'modal': None, 'indefinite': None, 'definite': None}
LEVELS = {'A1': 1, 'A2': 2, 'B1': 3, 'B2': 4, 'C1': 5}

# Грамматические слова: Oxford даёт им и знаменательную часть речи (that adv.),
# но как карточки они бесполезны — «that → настолько» ничему не учит.
GRAMMAR = {
    'that', 'all', 'so', 'not', 'be', 'have', 'do', 'will', 'would', 'shall',
    'should', 'can', 'could', 'may', 'might', 'must', 'some', 'any', 'more',
    'most', 'much', 'many', 'such', 'than', 'then', 'as', 'if', 'or', 'and',
    'but', 'about', 'just', 'very', 'too', 'also', 'only', 'even', 'still',
    'yet', 'ever', 'else', 'own', 'other', 'both', 'each', 'same', 'one',
}
STRESS = '́'

# --- темы ---------------------------------------------------------------
# WordNet раскладывает значения по 45 «лексикографическим файлам». Часть из них
# — готовые темы (noun.food, noun.animal), часть слишком абстрактна: все
# прилагательные лежат в одном adj.all, а noun.act и noun.state — это просто
# «действие» и «состояние». Абстрактные оставляем без темы: слово от этого не
# пропадает, просто не попадает в подборки.
WN_LEXNAMES = """adj.all adj.pert adv.all noun.Tops noun.act noun.animal noun.artifact
noun.attribute noun.body noun.cognition noun.communication noun.event noun.feeling
noun.food noun.group noun.location noun.motive noun.object noun.person
noun.phenomenon noun.plant noun.possession noun.process noun.quantity noun.relation
noun.shape noun.state noun.substance noun.time verb.body verb.change verb.cognition
verb.communication verb.competition verb.consumption verb.contact verb.creation
verb.emotion verb.motion verb.perception verb.possession verb.social verb.stative
verb.weather adj.ppl""".split()

WN_SS_TYPE = {'1': 'n', '2': 'v', '3': 'adj', '4': 'adv', '5': 'adj'}

# Ручные правки там, где категория WordNet не совпадает с бытовым смыслом.
FIXES = {
    'eat': 'Еда', 'feed': 'Еда', 'cook': 'Еда', 'taste': 'Еда', 'bake': 'Еда',
    'walk': 'Движение', 'swim': 'Движение', 'jump': 'Движение',
}

# verb.consumption сюда не входит: кроме eat там лежат use, apply, employ,
# afford — «использовать» в смысле «потреблять». Нужные глаголы добираем в FIXES.
THEMES = {
    'noun.food': 'Еда',
    'noun.animal': 'Животные',
    'noun.plant': 'Растения',
    'noun.body': 'Тело',           'verb.body': 'Тело',
    'noun.person': 'Люди',         'noun.group': 'Люди',
    'noun.time': 'Время',
    'noun.location': 'Места',      'noun.object': 'Места',
    'noun.artifact': 'Вещи',
    'noun.substance': 'Вещества',
    'noun.feeling': 'Чувства',     'verb.emotion': 'Чувства',
    'noun.possession': 'Деньги',   'verb.possession': 'Деньги',
    'verb.motion': 'Движение',
    'noun.communication': 'Речь',  'verb.communication': 'Речь',
    'verb.perception': 'Восприятие',
    'noun.cognition': 'Мышление',  'verb.cognition': 'Мышление',
    'verb.creation': 'Творчество',
    'verb.competition': 'Спорт',
    'noun.phenomenon': 'Природа',  'verb.weather': 'Природа',
    'noun.quantity': 'Числа',      'noun.shape': 'Числа',
}

def wordnet_themes(path='dict/index.sense'):
    """word -> {часть речи: тема} по первому (самому частому) значению."""
    best = collections.defaultdict(dict)
    for line in open(path, encoding='utf-8'):
        parts = line.split()
        if len(parts) < 3:
            continue
        key, sense_no = parts[0], int(parts[2])
        word = key.split('%')[0].replace('_', ' ')
        try:
            head = key.split('%')[1].split(':')
            pos, lex = WN_SS_TYPE.get(head[0]), int(head[1])
        except (IndexError, ValueError):
            continue
        if pos is None or lex >= len(WN_LEXNAMES):
            continue
        prev = best[word].get(pos)
        if prev is None or sense_no < prev[0]:
            best[word][pos] = (sense_no, WN_LEXNAMES[lex])
    return best

def clean_ru(s):
    s = unicodedata.normalize('NFD', s.strip().lower()).replace(STRESS, '')
    return unicodedata.normalize('NFC', s)

# ------------------------------------------------- Oxford: слово, ч.р., уровень

def parse_oxford(path):
    text = '\n'.join(p.extract_text() for p in pypdf.PdfReader(path).pages)
    out, level = {}, None
    for raw in text.split('\n'):
        line = raw.strip()
        if line in LEVELS:
            level = LEVELS[line]
            continue
        if level is None or not line or line.startswith('©') or line.startswith('The Oxford'):
            continue
        line = re.sub(r'\([^)]*\)', ' ', line)          # «bear (deal with) v.» → «bear v.»
        m = re.match(r'^([a-zA-Z][a-zA-Z\'\- ]*?)\s+((?:[a-z]+\.?,?\s*)+)$', line)
        if not m:
            continue
        head, pos_part = m.group(1).strip(), m.group(2)
        # Аббревиатуры (IT, CD, TV) при lower() склеивались бы со словами:
        # из-за «IT n.» местоимение it получало перевод «ай-ти».
        if head.isupper() and len(head) > 1:
            continue
        word = head.split(',')[0].strip().lower()       # «a, an» → «a»
        if not re.fullmatch(r"[a-z][a-z\-']*", word):
            continue
        poses = [POS_MAP.get(p.strip(' .'), None) for p in pos_part.split(',')]
        poses = [p for p in poses if p]
        prev = out.get(word)
        if prev:
            prev['pos'] += [p for p in poses if p not in prev['pos']]
            prev['lvl'] = min(prev['lvl'], level)
        else:
            out[word] = {'pos': poses, 'lvl': level}
    return out

oxford = parse_oxford('ox3000.pdf')
for w, rec in parse_oxford('ox5000.pdf').items():
    if w in oxford:
        oxford[w]['lvl'] = min(oxford[w]['lvl'], rec['lvl'])
        oxford[w]['pos'] += [p for p in rec['pos'] if p not in oxford[w]['pos']]
    else:
        oxford[w] = rec

print(f'Oxford: {len(oxford)} слов')
print('  по уровням:', collections.Counter(r['lvl'] for r in oxford.values()).most_common())

# --------------------------------------------- FreeDict: переводы по частям речи

root = ET.parse('eng-rus/eng-rus.tei').getroot()
fd = collections.defaultdict(lambda: {'ipa': None, 'by_pos': collections.defaultdict(list)})

for entry in root.iter(TEI + 'entry'):
    orth = entry.find('.//t:form/t:orth', NS)
    if orth is None or not orth.text:
        continue
    word = orth.text.strip().lower()
    if word not in oxford:
        continue
    rec = fd[word]

    if rec['ipa'] is None:
        for pron in entry.findall('.//t:form/t:pron', NS):
            if pron.text and IPA_OK.match(pron.text.strip()):
                rec['ipa'] = pron.text.strip()
                break

    poses = {p.text for p in entry.findall('.//t:gramGrp/t:pos', NS) if p.text}
    # Викисловарь метит April, Monday, Internet как имена собственные (pn).
    # В списках Oxford личных имён нет, поэтому здесь pn — обычное существительное.
    if 'pn' in poses:
        poses.add('n')
    pos = next((p for p in ('n', 'v', 'adj', 'adv') if p in poses), None)
    if pos is None:
        continue

    for sense in entry.findall('.//t:sense', NS):
        cit = sense.find('t:cit[@type="trans"]', NS)
        if cit is None:
            continue
        definition = ' '.join(d.text or '' for d in sense.iter(TEI + 'def'))
        if BAD_SENSE.search(definition):
            continue
        for q in cit.findall('t:quote', NS):
            if not q.text:
                continue
            t = clean_ru(q.text)
            if CYR_OK.match(t) and 1 < len(t) < 22 and t not in rec['by_pos'][pos]:
                rec['by_pos'][pos].append(t)

# ------------------------------------------------------------------ частотность

rank = {}
for i, line in enumerate(open('freq_subs.txt', encoding='utf-8')):
    p = line.split()
    if p and p[0].lower() not in rank:
        rank[p[0].lower()] = i

# ----------------------------------------------------------------------- сборка

wn = wordnet_themes()
out, dropped = [], collections.Counter()
for word, ox in oxford.items():
    if not ox['pos'] or word in GRAMMAR:
        dropped['служебное слово'] += 1
        continue
    rec = fd.get(word)
    if not rec:
        dropped['нет в переводном словаре'] += 1
        continue

    # Значения берём в порядке частей речи, указанном Oxford: первая — основная.
    trans = []
    for pos in ox['pos']:
        for t in rec['by_pos'].get(pos, []):
            if t not in trans and t != word:
                trans.append(t)
    if not trans:
        dropped['нет годных переводов'] += 1
        continue

    # Викторина спрашивает первый перевод, поэтому ручную правку выносим вперёд.
    if word in PRIMARY:
        forced = PRIMARY[word]
        trans = [forced] + [t for t in trans if t != forced]

    item = {'w': word, 't': trans[:4], 'l': ox['lvl']}
    if rec['ipa']:
        item['i'] = rec['ipa']

    # Тему берём строго по основной части речи из Oxford. Перебирать остальные
    # нельзя: тогда «well adv.» получает тему от значения «колодец», «use v.» —
    # от verb.consumption («Еда»), а «young adj.» — от «детёныша» в «Животных».
    hit = wn.get(word, {}).get(ox['pos'][0])
    if word in FIXES:
        item['c'] = FIXES[word]
    elif hit and hit[1] in THEMES:
        item['c'] = THEMES[hit[1]]

    out.append(item)

out.sort(key=lambda e: (e['l'], rank.get(e['w'], 999999)))

print(f'\nИтог: {len(out)} слов')
for k, v in dropped.most_common():
    print(f'  отсеяно, {k}: {v}')
print(f'  с транскрипцией: {sum(1 for e in out if "i" in e)}')
print('  по уровням:', collections.Counter(e['l'] for e in out).most_common())

print('\nПервые 15 (уровень A1, по частотности):')
for e in out[:15]:
    print(f"  {e['w']:<12} {e.get('i',''):<18} → {', '.join(e['t'])}")

themed = collections.Counter(e['c'] for e in out if 'c' in e)
print(f'\nС темой: {sum(themed.values())} из {len(out)}')
for theme, n in themed.most_common():
    sample = [e['w'] for e in out if e.get('c') == theme][:5]
    print(f'  {theme:<12} {n:>4}   {", ".join(sample)}')

print('\nПроверка ранее проблемных:')
for w in ('see', 'go', 'water', 'book', 'time', 'light', 'well', 'back', 'want', 'run', 'like'):
    e = next((x for x in out if x['w'] == w), None)
    print(f"  {w:<8} → {', '.join(e['t']) if e else '— отсеяно —'}")

json.dump(out, open('dictionary.json', 'w', encoding='utf-8'), ensure_ascii=False, separators=(',', ':'))
import os
print(f"\nРазмер: {os.path.getsize('dictionary.json')/1024:.0f} KB")
