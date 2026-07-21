# Публичные правовые документы

Эти файлы — копии тех, что лежат в `interval/` и попадают в бандл приложения.
В приложении документы открываются из бандла: мгновенно и без интернета.
Здесь они нужны для **публичных ссылок в App Store Connect**.

## Как включить публикацию

GitHub Pages включается один раз, вручную:

**Settings → Pages → Source: Deploy from a branch → Branch: `main`, папка `/docs` → Save**

Через минуту документы будут доступны по адресам:

- https://udevwork.github.io/interval/privacy.html
- https://udevwork.github.io/interval/terms.html

Первую ссылку нужно вставить в App Store Connect в поле **Privacy Policy URL**,
вторую — в **License Agreement / Terms of Use** (или в описание приложения).

## Важно про синхронизацию

Канонические версии лежат в `interval/privacy.html` и `interval/terms.html`.
После правки текста скопируйте их сюда, иначе версия в приложении и версия в
вебе разойдутся:

```sh
cp interval/privacy.html interval/terms.html docs/
```

## Почему не raw.githubusercontent.com

Raw-ссылки отдают HTML с типом `text/plain`: браузер и WKWebView покажут
исходный код страницы вместо самой страницы. Для App Store Connect это тоже
не годится.
