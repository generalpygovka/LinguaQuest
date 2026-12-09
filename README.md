# LinguaQuest

## Предметна область

Навчальний застосунок для коротких уроків англійської мови.

## Користувач

Людина, яка починає вивчати англійську та тренує переклад слів.

## Основний сценарій

Користувач обирає урок у каталозі, відповідає на запитання
та переглядає результат. Назву уроку можна змінити
в модальному редакторі.

Правильна відповідь дає 1 бал. Перша помилка дозволяє повторну
спробу, друга завершує запитання з 0 балів і показує переклад.
Підказка не витрачає спробу.

Після завершення запитання кнопка «Про слово» відкриває
словникову картку. Визначення англійською завантажуються
із сервера. Повернення до уроку зберігає його стан і бали.

Повернення до каталогу зберігає незавершене проходження.
Повторне проходження скидає результат. Назви та прогрес
зберігаються в пам’яті протягом роботи застосунку.

## Основні сутності

| Сутність | Дані |
|----------|------|
| Question | Слово, варіанти, правильний індекс, необов’язкова підказка |
| Lesson | UUID, назва та масив запитань |
| WordDefinition | Слово, необов’язкова транскрипція, частина мови та визначення |

## Архітектура

iOS використовує MVVM та окремий AppRouter для навігації.

Спільна бібліотека LinguaQuestCore містить моделі,
репозиторії, правила проходження LessonSession
та мережевий клієнт словника.

Правила проходження використовуються в iOS і консольній версії.
Словникова картка інтегрована в iOS-застосунок.

Реалізовані патерни: Builder, Decorator та Observer.

Мережевий сервіс доступний через протокол DictionaryService.
Залежності передаються через ініціалізатори.
WordDetailsViewModel оновлює стан інтерфейсу на MainActor.

## Серверне джерело даних

Використовується Free Dictionary API:
https://dictionaryapi.dev/

- Базова адреса: https://api.dictionaryapi.dev
- Метод: GET.
- Endpoint: /api/v2/entries/en/{word}.
- Параметр word передається в шляху.
- Формат відповіді: JSON.
- Авторизація та API-ключ не потрібні.

URLSessionDictionaryService виконує асинхронний запит,
перевіряє HTTP-статус і декодує відповідь через JSONDecoder
у типізовані Decodable-моделі.

Окремо обробляються транспортна помилка, невдалий HTTP-статус,
неочікувана відповідь і помилка декодування.

Картка показує завантаження, визначення, відсутність даних
або зрозуміле повідомлення про помилку. Для порожнього
результату й помилки доступна кнопка «Повторити».

Для словникових карток потрібне підключення до інтернету.
Власний сервер запускати не потрібно.

## Конструкції Swift

| Конструкція | Приклад |
|-------------|---------|
| struct | Question, Lesson, WordDefinition |
| class | AnswerChecker, LessonSession |
| actor | URLSessionDictionaryService |
| protocol | AnswerChecking, LessonCatalogRepository, DictionaryService |
| enum | AnswerResult, AppRoute, WordDetailsViewModel.State |
| let і var | Незмінні моделі та змінний стан проходження |
| Властивості та init | Question, Lesson, LessonSession |
| Обчислювані властивості | Lesson.questionCount, currentQuestion |
| Методи | submitAnswer(...), restart(), lookup(word:) |
| Колекції | Question.options, Lesson.questions, масив визначень |
| Optional | Question.hint, currentQuestion, WordDefinition.phonetic |
| Безпечне розгортання | if let, guard let |
| Умови та цикли | if, guard, switch, for, while |
| Обробка помилок | throws, throw, do/catch |
| Асинхронність | async/await, URLSession.data(for:) |
| Декодування JSON | Decodable, JSONDecoder |

Спільні компоненти: Sources/LinguaQuestCore.
Консольний сценарій: Sources/LinguaQuestCLI/main.swift.
Інтерфейс і ViewModel: iOS/LinguaQuest/LinguaQuest.

## Підготовка та запуск

Xcode: 16.2. Мінімальна версія iOS: 18.2.

1. Клонувати весь репозиторій у папку LinguaQuest.
2. Відкрити iOS/LinguaQuest/LinguaQuest.xcodeproj.
3. За потреби встановити компонент iOS Simulator.
4. Вибрати схему LinguaQuest і симулятор iPhone.
5. Натиснути Run.

Спільний пакет підключено локально.
Зовнішніх пакетних залежностей немає.

Консоль із кореня репозиторію:

```bash
swift run LinguaQuestCLI
```

У налаштованому Windows-середовищі:

```bash
swift run --build-system native LinguaQuestCLI
```

## Перевірки

| Набір | Кількість | Запуск |
|-------|-----------|--------|
| Тести спільного пакета | 22 | swift test |
| iOS-тести | 28 | Схема LinguaQuest, ⌘U |

На Windows:

```bash
swift test --build-system native
```

Мережеві тести використовують підставний URLProtocol.
Тести ViewModel використовують підставний DictionaryService.
Автоматичні перевірки не залежать від зовнішнього API.

Реальне завантаження визначень apple та book перевірено
в iOS-застосунку.

Для керованого відтворення порожнього результату,
транспортної, HTTP-помилки та помилки декодування
використовується DemoDictionaryService.
Порядок перемикання описано в docs/lab4-ui.md.
Після перевірки відновлюється URLSessionDictionaryService.

Перевірку навігації третьої практичної виконано
на iPhone SE (3rd generation) та iPhone 16 Pro.
Сценарій і зображення наведено в docs/navigation.md.

## Документація

- [Архітектура, SOLID і залежності](docs/architecture.md).
- [Навігація та інтерфейс третьої практичної](docs/navigation.md).
- [Каталог і перейменування уроків](docs/lab3-data.md).
- [Опис API та мережевого клієнта](docs/lab4-api.md).
- [Словникова картка та перевірка її станів](docs/lab4-ui.md).

## Внесок учасників

- Олексій — generalpygovka: Question, консольний сценарій,
  LessonSession, LessonViewModel, екрани, Router, прогрес,
  анімація та інтеграція.
  У четвертій практичній: контракт DictionaryService,
  WordDetailsViewModel, словникова картка, навігація до неї,
  DemoDictionaryService, 8 нових iOS-тестів
  і підключення реального клієнта.

- Діана — dii02-svg: Lesson, перевіряльник, спільний пакет,
  репозиторії, Builder, Decorator, каталог,
  LessonCatalogViewModel і тести компонентів та каталогу.
  У четвертій практичній: URLSessionDictionaryService,
  Decodable-моделі відповіді, обробка мережевих помилок,
  9 тестів клієнта та документація API.
