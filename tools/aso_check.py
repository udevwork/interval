"""
Проверка лимитов App Store Connect для текстов из docs/aso.md.

Apple молча обрезает или не даёт сохранить поле, если превысить лимит,
поэтому длины лучше проверять до вставки.
"""
import re, sys, pathlib

LIMITS = {
    "Название": 30,
    "Подзаголовок": 30,
    "Ключевые слова": 100,
    "Промотекст": 170,
    "Описание": 4000,
    "Что нового": 4000,
}

text = pathlib.Path(__file__).parent.parent.joinpath("docs/aso.md").read_text(encoding="utf-8")

# Каждый раздел: «## Название · 30 символов» и следом блоки в ``` ```
sections = re.split(r"^## ", text, flags=re.M)[1:]
failed = 0

for section in sections:
    title = section.split("\n", 1)[0].split("·")[0].strip()
    limit = LIMITS.get(title)
    if limit is None:
        continue
    blocks = re.findall(r"```\n(.*?)```", section, flags=re.S)
    for i, block in enumerate(blocks, 1):
        body = block.rstrip("\n")
        n = len(body)
        ok = n <= limit
        if not ok:
            failed += 1
        mark = "OK  " if ok else "ПЕРЕБОР"
        label = f"{title}" + (f" (вариант {i})" if len(blocks) > 1 else "")
        print(f"  {mark} {label:<28} {n:>4} / {limit}")

# Ключевые слова: проверяем формат отдельно
kw = re.search(r"^## Ключевые слова.*?```\n(.*?)```", text, flags=re.S | re.M)
if kw:
    line = kw.group(1).strip()
    if " " in line:
        print("  ПЕРЕБОР Ключевые слова: есть пробелы, они тратят лимит")
        failed += 1
    words = [w for w in line.split(",") if w]
    dupes = {w for w in words if words.count(w) > 1}
    if dupes:
        print(f"  ПЕРЕБОР Ключевые слова: повторы {dupes}")
        failed += 1
    print(f"  ключевых слов: {len(words)}")

print("\nВсе поля влезают" if not failed else f"\nПроблем: {failed}")
sys.exit(1 if failed else 0)
