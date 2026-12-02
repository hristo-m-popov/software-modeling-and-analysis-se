# Letterboxd – социална мрежа за любители на киното

**Факултетен номер:** 2401321008

## Описание на проекта

Letterboxd е социална мрежа за любители на киното, в която потребителите водят дневник на гледаните филми, оценяват ги, пишат ревюта, създават списъци с филми, коментират и следват други потребители.

Проектът включва:

- **Концептуален модел** (нотация на Chen) и **логически модел** (Crow's Foot) на базата данни.
- **База данни в MS SQL Server** (`LetterboxdDB`) с 13 таблици, съхранени процедури, функция и тригер, попълнена с примерни данни.
- **Склад от данни** (`LetterboxdDW`) със звездна схема: 3 факт таблици, 6 измерения и 2 bridge таблици, заредени чрез ETL процедура.
- **Диаграма на склада** (UML нотация).
- **Power BI доклад** с визуализации върху склада.

## Структура на папката

```
.
├── README.md
├── diagrams/
│   ├── conceptual_chen.drawio / .png
│   ├── logical_crows_foot.drawio / .png
│   └── data_warehouse_uml.drawio / .png
├── sql/
│   ├── letterboxd_database.sql
│   ├── letterboxd_data_warehouse.sql
│   └── letterboxd_more_data.sql
└── powerbi/
    ├── Letterboxd_Report.pbix
    └── Letterboxd_Report.pdf
```

_(Промени имената на папките и файловете така, че да съвпадат с това, което си качил.)_

## Какво съдържа базата данни

**Основни таблици:** `Users`, `Film`, `Person`, `Genre`, `Tag`, `DiaryEntry`, `Comment`, `FilmList`.

**Междинни таблици (връзки „много към много"):** `ListItem`, `FilmCredit`, `FilmGenre`, `EntryTag`, `Follow`.

**Програмни обекти:**

| Обект | Име | Какво прави |
|---|---|---|
| Функция | `fn_FilmAverageRating` | Връща средната оценка на филм. |
| Тригер | `trg_DiaryEntry_SetRewatch` | Маркира нов запис в дневника като повторно гледане, ако потребителят вече е гледал филма. |
| Процедура | `sp_AddDiaryEntry` | Добавя запис в дневника след проверка на потребителя, филма и оценката. |
| Процедура | `sp_GetTopFilms` | Връща най-високо оценените филми. |

## Какво съдържа складът от данни

- **Факт таблици:** `FactWatch` (гледания), `FactComment` (коментари), `FactListAdd` (добавяния в списъци).
- **Измерения:** `DimDate`, `DimUser`, `DimFilm`, `DimGenre`, `DimList`, `DimTag`.
- **Bridge таблици:** `BridgeFilmGenre`, `BridgeWatchTag`.
- **ETL:** процедурата `sp_LoadDW` изчиства склада и го зарежда наново от `LetterboxdDB`.

## Инсталация и стартиране

### Изисквания

- Microsoft SQL Server (например Express) и SQL Server Management Studio (SSMS).
- Power BI Desktop (само Windows).
- draw.io (за отваряне на диаграмите).

### Стъпки

1. **Създай базата данни.** Отвори `sql/letterboxd_database.sql` в SSMS и го изпълни (F5). Скриптът създава `LetterboxdDB`, таблиците, функцията, тригера, процедурите и първоначалните данни.
2. **Създай склада.** Отвори `sql/letterboxd_data_warehouse.sql` и го изпълни. Създава се `LetterboxdDW`, който се зарежда от `LetterboxdDB`.
3. **Добави повече данни.** Отвори `sql/letterboxd_more_data.sql` и го изпълни. Добавя още филми, потребители, записи в дневника, коментари и списъци, след което сам презарежда склада.
4. **Отвори доклада.** Отвори `powerbi/Letterboxd_Report.pbix` в Power BI Desktop. Ако данните не се виждат или сървърът ти е с друго име, избери **Преобразуване на данни → Настройки на източника на данни** и въведи името на твоя сървър, после натисни **Обновяване**.

Скриптовете се пускат по реда по-горе и по веднъж. За да започнеш наново, изтрий двете бази:

```sql
USE master;
ALTER DATABASE LetterboxdDW SET SINGLE_USER WITH ROLLBACK IMMEDIATE;
DROP DATABASE LetterboxdDW;
ALTER DATABASE LetterboxdDB SET SINGLE_USER WITH ROLLBACK IMMEDIATE;
DROP DATABASE LetterboxdDB;
```

### Примерни заявки

```sql
-- Средна оценка на филм
SELECT title, dbo.fn_FilmAverageRating(film_id) AS avg_rating FROM Film;

-- Добавяне на запис в дневника (тригерът маркира повторните гледания)
EXEC sp_AddDiaryEntry @user_id = 1, @film_id = 2, @watched_date = '2026-11-20', @rating = 4.5;

-- Топ филми
EXEC sp_GetTopFilms @min_entries = 2;
```

## Power BI доклад

Докладът е изграден върху `LetterboxdDW` и съдържа:

- Гледания по месец (линейна диаграма)
- Средна оценка по жанр (стълбовидна диаграма)
- Гледания по държава на потребителя (стълбовидна диаграма)
- Топ 10 филма по брой гледания (таблица)

## Използвани технологии

MS SQL Server (T-SQL), SQL Server Management Studio, draw.io, Power BI Desktop, Git и GitHub.
