# Ответ на Guideline 2.1 — Information Needed

Это не претензия к приложению, а запрос информации. Apple рассылает его новым
приложениям, когда поле **App Review Information → Notes** пустое. Замечаний к
функциональности, контенту или языку интерфейса в письме нет.

Что нужно сделать:

1. Записать видео на реальном устройстве (сценарий ниже).
2. Вставить текст ниже в **App Store Connect → App Review Information → Notes**.
3. Ответить в Resolution Center тем же текстом и приложить запись.

Notes сохраняются между сабмитами — заполнив один раз, этот вопрос больше
не получишь.

---

## Текст для поля Notes и для ответа в Resolution Center

> **Заполни пункт 2 сам** — я не знаю, на каких устройствах ты тестировал,
> а выдумывать список нельзя: Apple сверяет его с крэш-логами.

```
Thank you for reviewing our app. Please find the requested information below.

1. SCREEN RECORDING

A screen recording is attached to this message. It was captured on a physical
iPhone running iOS 26 and shows: app launch, the onboarding screen, dictionary
search, adding a word to favourites, browsing words by topic, the review game
(both a correct and an incorrect answer), the notification permission prompt,
the settings screen, and the full subscription flow including the paywall,
Restore Purchases, and the Privacy Policy / Terms of Use links.

The app has no account registration, login, or account deletion, and no
user-generated content, so those flows are not applicable.

2. DEVICES AND OPERATING SYSTEMS TESTED

[ЗАПОЛНИТЬ: например «iPhone 15 Pro, iOS 26.0» — перечисли реальные
устройства и версии, на которых ты запускал сборку]

3. PURPOSE AND TARGET AUDIENCE

interval is a vocabulary app that helps Russian speakers learn English words
using spaced repetition.

Problem it solves: most language-learning apps bundle courses, lessons, badges,
levels and gamified characters. Learners spend more time navigating the
interface than actually memorising words. Many users only want to build
vocabulary and nothing else.

Value it provides: the app does exactly one thing. It shows an English word
with six possible Russian translations; the user picks the correct one. Words
answered incorrectly return within 90 seconds. Words answered correctly return
after 4 hours, then 8, then 16, each interval doubling. Twenty words are kept
in active rotation at a time; once a word is learned it leaves rotation and a
new one takes its place, moving gradually from CEFR level A1 to C1.

Target audience: Russian-speaking adults who already know they want to expand
their English vocabulary — beginners through advanced learners. The interface
is in Russian; the words being learned are English.

4. HOW TO SET UP AND ACCESS THE MAIN FEATURES

No account, login, or credentials are required. There is nothing to configure.
All content is bundled with the app and works fully offline.

- Launch the app. An onboarding screen explains how it works. Tap "Начать".
- Tab 1 "Поиск" (Search): type an English word (e.g. "water") or a Russian
  translation. Results appear instantly with IPA transcription and CEFR level.
  Tap the star to add a word to favourites. With an empty search field, the
  chips below the field let you browse words by CEFR level or by topic.
- Tab 2 "Игра" (Game): the review session. A word is shown with six
  translations; tap one. A correct answer is highlighted green, an incorrect
  one red with the correct answer also shown. The button "Напоминания"
  requests notification permission.
- Tab 3 "Настройки" (Settings): daily streak statistics, a slider that selects
  which CEFR level new words are drawn from, and the "Премиум" button.

TO REACH THE SUBSCRIPTION SCREEN DIRECTLY: open tab 3 "Настройки" and tap the
orange "Премиум" button. This opens the paywall immediately, with no
preconditions.

Note on the free tier: the app is free until the user has learned 25 words,
after which a subscription is required. Reaching that limit naturally takes
many sessions, so the "Премиум" button in Settings is the intended way for the
reviewer to inspect the purchase flow.

The paywall displays the subscription title, duration, and price, the auto-
renewal disclosure, a Restore Purchases button, and links to the Privacy Policy
and Terms of Use. Both documents open inside the app and are also published at:
https://udevwork.github.io/interval/privacy.html
https://udevwork.github.io/interval/terms.html

5. EXTERNAL SERVICES AND TOOLS

- Apple StoreKit / App Store — all payment processing.
- RevenueCat (https://www.revenuecat.com) — subscription status management.
  It receives an anonymous device identifier and the subscription state. It
  receives no personal data and no learning content.

There is no backend of our own, no user accounts, no authentication service,
no analytics or attribution SDK, no advertising, no tracking, and no AI or
machine-learning service. Network access is used only for the subscription.

The dictionary is compiled offline and shipped inside the app binary. It draws
on openly licensed data:
- English–Russian translations and IPA transcriptions: FreeDict eng-rus,
  derived from Wiktionary, licensed CC BY-SA 3.0.
- Semantic topic categories: Princeton WordNet 3.1, WordNet License.
- Word frequency ordering: OpenSubtitles 2018 frequency lists, CC BY-SA 4.0.
Attribution for these sources is included in the app's Terms of Use.

6. REGIONAL DIFFERENCES

The app functions identically in all regions. There is no geo-targeting, no
region-specific content, and no feature that is enabled or disabled by
location. The entire dictionary ships with the app and is the same everywhere.

The user interface is available in Russian only. Subscription pricing follows
standard App Store regional pricing set in App Store Connect.

7. REGULATED INDUSTRY OR PROTECTED THIRD-PARTY MATERIAL

The app does not operate in a regulated industry. It provides general-purpose
language-learning content only. It makes no medical, financial or legal claims,
offers no certification, and is not affiliated with or endorsed by any
educational institution, publisher, or examination body.

The linguistic data bundled with the app comes from the openly licensed sources
listed in section 5 (CC BY-SA 3.0, CC BY-SA 4.0, and the WordNet License).
Attribution for each is included in the app's Terms of Use as those licences
require. Word difficulty is labelled using the Common European Framework of
Reference (CEFR), which is a public reference standard.
```

---

## Сценарий записи экрана

Обязательно **на реальном устройстве** с iOS 26, не в симуляторе — они
проверяют это по метаданным видео. Запись начинается с домашнего экрана.

Порядок такой, чтобы закрыть все пункты из письма:

1. **Запуск** — тап по иконке на домашнем экране.
2. **Онбординг** — задержаться, чтобы текст было видно, тап «Начать».
3. **Поиск** — ввести `water`, показать результаты с транскрипцией и уровнем.
   Тапнуть звёздочку у любого слова.
4. **Полки** — очистить поле поиска, тапнуть чип «Еда», прокрутить список.
5. **Игра** — ответить правильно (зелёная подсветка), потом намеренно
   ошибиться (красная подсветка и показ верного ответа).
6. **Уведомления** — тапнуть «Напоминания», показать системный запрос,
   нажать «Разрешить». Это единственное чувствительное разрешение в
   приложении, и его нужно показать явно.
7. **Настройки** — показать серию, подвигать слайдер уровня.
8. **Пейвол** — тап «Премиум». Задержаться на цене, периоде и тексте про
   автопродление. Открыть «Конфиденциальность», пролистать, закрыть.
9. **Покупка** — тап «Подписаться», пройти покупку в песочнице до конца,
   показать состояние «Подписка активна».
10. **Возврат в приложение** — показать, что доступ открыт.

Чего в записи быть **не должно**: ускоренной перемотки, монтажных склеек и
чёрных экранов. Ревьюеру нужен непрерывный проход.

---

## Заодно про скриншоты в карточке

В подсказках письма отдельно упомянут Guideline 2.3.3: скриншоты должны
показывать приложение в работе, а не заставку и не титульную картинку. Наши
скриншоты по списку из `aso.md` этому соответствуют — на них живые экраны.
Но **первым скриншотом не ставь онбординг**: формально это splash-подобный
экран, и придирка возможна. Первым — экран игры со словом и вариантами.
