/* =====================================================================
   Letterboxd Data Warehouse - MS SQL Server
   Курсова работа: Софтуерно моделиране и анализ

   Създава базата LetterboxdDW (звездна схема: 3 факт таблици,
   6 измерения, 2 bridge таблици) и я пълни от LetterboxdDB.

   Изисквания: LetterboxdDB трябва да съществува на същия сървър.
   Как се пуска: отвори файла в SSMS и натисни Execute (F5).
   За да презаредиш данните по-късно (след промени в LetterboxdDB):
       USE LetterboxdDW; EXEC sp_LoadDW;
   ===================================================================== */

IF DB_ID('LetterboxdDW') IS NULL
    CREATE DATABASE LetterboxdDW;
GO

USE LetterboxdDW;
GO

/* =====================================================================
   1. ИЗМЕРЕНИЯ (DIMENSIONS)
   ===================================================================== */

CREATE TABLE DimDate (
    date_key    INT           NOT NULL PRIMARY KEY,   -- формат yyyymmdd
    full_date   DATE          NOT NULL UNIQUE,
    [day]       INT           NOT NULL,
    [month]     INT           NOT NULL,
    month_name  NVARCHAR(20)  NOT NULL,
    [quarter]   INT           NOT NULL,
    [year]      INT           NOT NULL,
    [weekday]   NVARCHAR(20)  NOT NULL
);

CREATE TABLE DimUser (
    user_key       INT IDENTITY(1,1) PRIMARY KEY,
    user_id        INT           NOT NULL UNIQUE,     -- ID от LetterboxdDB
    username       NVARCHAR(50)  NOT NULL,
    country        NVARCHAR(50)  NULL,
    is_pro         BIT           NOT NULL,
    registered_at  DATETIME      NOT NULL
);

CREATE TABLE DimFilm (
    film_key       INT IDENTITY(1,1) PRIMARY KEY,
    film_id        INT           NOT NULL UNIQUE,
    title          NVARCHAR(200) NOT NULL,
    release_year   INT           NULL,
    decade         INT           NULL,
    runtime_min    INT           NULL,
    [language]     NVARCHAR(50)  NULL
);

CREATE TABLE DimGenre (
    genre_key      INT IDENTITY(1,1) PRIMARY KEY,
    genre_id       INT           NOT NULL UNIQUE,
    name           NVARCHAR(50)  NOT NULL
);

CREATE TABLE DimList (
    list_key       INT IDENTITY(1,1) PRIMARY KEY,
    list_id        INT           NOT NULL UNIQUE,
    title          NVARCHAR(150) NOT NULL,
    is_public      BIT           NOT NULL
);

CREATE TABLE DimTag (
    tag_key        INT IDENTITY(1,1) PRIMARY KEY,
    tag_id         INT           NOT NULL UNIQUE,
    name           NVARCHAR(50)  NOT NULL
);

/* =====================================================================
   2. ФАКТ ТАБЛИЦИ (FACTS)
   ===================================================================== */

-- Grain: един запис в дневника.
-- watch_key е равен на entry_id от източника (degenerate key),
-- за да може bridge таблицата за таговете да се свърже лесно.
CREATE TABLE FactWatch (
    watch_key      INT           NOT NULL PRIMARY KEY,
    date_key       INT           NOT NULL,
    user_key       INT           NOT NULL,
    film_key       INT           NOT NULL,
    rating         DECIMAL(2,1)  NULL,
    is_rewatch     BIT           NOT NULL,
    runtime_min    INT           NULL,
    CONSTRAINT FK_FactWatch_Date FOREIGN KEY (date_key) REFERENCES DimDate(date_key),
    CONSTRAINT FK_FactWatch_User FOREIGN KEY (user_key) REFERENCES DimUser(user_key),
    CONSTRAINT FK_FactWatch_Film FOREIGN KEY (film_key) REFERENCES DimFilm(film_key)
);

-- Grain: един коментар.
CREATE TABLE FactComment (
    comment_key    INT           NOT NULL PRIMARY KEY,   -- = comment_id от източника
    date_key       INT           NOT NULL,
    user_key       INT           NOT NULL,               -- кой е написал коментара
    film_key       INT           NOT NULL,               -- филмът на записа, под който е коментарът
    comment_length INT           NOT NULL,
    CONSTRAINT FK_FactComment_Date FOREIGN KEY (date_key) REFERENCES DimDate(date_key),
    CONSTRAINT FK_FactComment_User FOREIGN KEY (user_key) REFERENCES DimUser(user_key),
    CONSTRAINT FK_FactComment_Film FOREIGN KEY (film_key) REFERENCES DimFilm(film_key)
);

-- Grain: един филм, добавен в списък.
CREATE TABLE FactListAdd (
    listadd_key    INT IDENTITY(1,1) PRIMARY KEY,
    date_key       INT           NOT NULL,
    user_key       INT           NOT NULL,               -- собственикът на списъка
    film_key       INT           NOT NULL,
    list_key       INT           NOT NULL,
    position       INT           NULL,
    CONSTRAINT FK_FactListAdd_Date FOREIGN KEY (date_key) REFERENCES DimDate(date_key),
    CONSTRAINT FK_FactListAdd_User FOREIGN KEY (user_key) REFERENCES DimUser(user_key),
    CONSTRAINT FK_FactListAdd_Film FOREIGN KEY (film_key) REFERENCES DimFilm(film_key),
    CONSTRAINT FK_FactListAdd_List FOREIGN KEY (list_key) REFERENCES DimList(list_key)
);

/* =====================================================================
   3. BRIDGE ТАБЛИЦИ (за M:N връзките)
   ===================================================================== */

CREATE TABLE BridgeFilmGenre (
    film_key       INT NOT NULL,
    genre_key      INT NOT NULL,
    CONSTRAINT PK_BridgeFilmGenre PRIMARY KEY (film_key, genre_key),
    CONSTRAINT FK_BridgeFilmGenre_Film  FOREIGN KEY (film_key)  REFERENCES DimFilm(film_key),
    CONSTRAINT FK_BridgeFilmGenre_Genre FOREIGN KEY (genre_key) REFERENCES DimGenre(genre_key)
);

CREATE TABLE BridgeWatchTag (
    watch_key      INT NOT NULL,
    tag_key        INT NOT NULL,
    CONSTRAINT PK_BridgeWatchTag PRIMARY KEY (watch_key, tag_key),
    CONSTRAINT FK_BridgeWatchTag_Watch FOREIGN KEY (watch_key) REFERENCES FactWatch(watch_key),
    CONSTRAINT FK_BridgeWatchTag_Tag   FOREIGN KEY (tag_key)   REFERENCES DimTag(tag_key)
);
GO

/* =====================================================================
   4. DimDate - генерира се, не се копира от LetterboxdDB
   Всеки ден от 2020-01-01 до 2030-12-31.
   ===================================================================== */

;WITH Dates AS (
    SELECT CAST('2020-01-01' AS DATE) AS d
    UNION ALL
    SELECT DATEADD(DAY, 1, d) FROM Dates WHERE d < '2030-12-31'
)
INSERT INTO DimDate (date_key, full_date, [day], [month], month_name, [quarter], [year], [weekday])
SELECT CONVERT(INT, CONVERT(CHAR(8), d, 112)),
       d,
       DAY(d),
       MONTH(d),
       DATENAME(MONTH, d),
       DATEPART(QUARTER, d),
       YEAR(d),
       DATENAME(WEEKDAY, d)
FROM Dates
OPTION (MAXRECURSION 0);
GO

/* =====================================================================
   5. ETL ПРОЦЕДУРА - зарежда склада от LetterboxdDB
   Може да се пуска многократно: първо изчиства, после зарежда наново.
   ===================================================================== */

CREATE PROCEDURE sp_LoadDW
AS
BEGIN
    SET NOCOUNT ON;

    BEGIN TRY
        BEGIN TRANSACTION;

        -- Изчистване (първо зависимите таблици)
        DELETE FROM BridgeWatchTag;
        DELETE FROM BridgeFilmGenre;
        DELETE FROM FactListAdd;
        DELETE FROM FactComment;
        DELETE FROM FactWatch;
        DELETE FROM DimTag;
        DELETE FROM DimList;
        DELETE FROM DimGenre;
        DELETE FROM DimFilm;
        DELETE FROM DimUser;

        -- Измерения
        INSERT INTO DimUser (user_id, username, country, is_pro, registered_at)
        SELECT user_id, username, country, is_pro, registered_at
        FROM LetterboxdDB.dbo.Users;

        INSERT INTO DimFilm (film_id, title, release_year, decade, runtime_min, [language])
        SELECT film_id, title, release_year, (release_year / 10) * 10, runtime_min, [language]
        FROM LetterboxdDB.dbo.Film;

        INSERT INTO DimGenre (genre_id, name)
        SELECT genre_id, name FROM LetterboxdDB.dbo.Genre;

        INSERT INTO DimList (list_id, title, is_public)
        SELECT list_id, title, is_public FROM LetterboxdDB.dbo.FilmList;

        INSERT INTO DimTag (tag_id, name)
        SELECT tag_id, name FROM LetterboxdDB.dbo.Tag;

        -- FactWatch: един ред на запис в дневника
        INSERT INTO FactWatch (watch_key, date_key, user_key, film_key, rating, is_rewatch, runtime_min)
        SELECT d.entry_id,
               CONVERT(INT, CONVERT(CHAR(8), d.watched_date, 112)),
               u.user_key,
               f.film_key,
               d.rating,
               d.is_rewatch,
               f.runtime_min
        FROM LetterboxdDB.dbo.DiaryEntry d
        INNER JOIN DimUser u ON u.user_id = d.user_id
        INNER JOIN DimFilm f ON f.film_id = d.film_id;

        -- FactComment: един ред на коментар
        INSERT INTO FactComment (comment_key, date_key, user_key, film_key, comment_length)
        SELECT c.comment_id,
               CONVERT(INT, CONVERT(CHAR(8), c.created_at, 112)),
               u.user_key,
               f.film_key,
               LEN(c.comment_text)
        FROM LetterboxdDB.dbo.Comment c
        INNER JOIN LetterboxdDB.dbo.DiaryEntry d ON d.entry_id = c.entry_id
        INNER JOIN DimUser u ON u.user_id = c.user_id
        INNER JOIN DimFilm f ON f.film_id = d.film_id;

        -- FactListAdd: един ред на филм в списък
        INSERT INTO FactListAdd (date_key, user_key, film_key, list_key, position)
        SELECT CONVERT(INT, CONVERT(CHAR(8), li.added_at, 112)),
               u.user_key,
               f.film_key,
               l.list_key,
               li.position
        FROM LetterboxdDB.dbo.ListItem li
        INNER JOIN LetterboxdDB.dbo.FilmList fl ON fl.list_id = li.list_id
        INNER JOIN DimList l ON l.list_id = li.list_id
        INNER JOIN DimUser u ON u.user_id = fl.user_id
        INNER JOIN DimFilm f ON f.film_id = li.film_id;

        -- Bridge таблици
        INSERT INTO BridgeFilmGenre (film_key, genre_key)
        SELECT f.film_key, g.genre_key
        FROM LetterboxdDB.dbo.FilmGenre fg
        INNER JOIN DimFilm  f ON f.film_id  = fg.film_id
        INNER JOIN DimGenre g ON g.genre_id = fg.genre_id;

        INSERT INTO BridgeWatchTag (watch_key, tag_key)
        SELECT et.entry_id, t.tag_key
        FROM LetterboxdDB.dbo.EntryTag et
        INNER JOIN DimTag t ON t.tag_id = et.tag_id;

        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH
END;
GO

-- Първоначално зареждане
EXEC sp_LoadDW;
GO

/* =====================================================================
   6. ПРОВЕРКА И ПРИМЕРНИ АНАЛИТИЧНИ ЗАЯВКИ
   ===================================================================== */

-- Брой редове във всяка таблица
SELECT 'DimDate' AS tbl, COUNT(*) AS cnt FROM DimDate
UNION ALL SELECT 'DimUser',        COUNT(*) FROM DimUser
UNION ALL SELECT 'DimFilm',        COUNT(*) FROM DimFilm
UNION ALL SELECT 'DimGenre',       COUNT(*) FROM DimGenre
UNION ALL SELECT 'DimList',        COUNT(*) FROM DimList
UNION ALL SELECT 'DimTag',         COUNT(*) FROM DimTag
UNION ALL SELECT 'FactWatch',      COUNT(*) FROM FactWatch
UNION ALL SELECT 'FactComment',    COUNT(*) FROM FactComment
UNION ALL SELECT 'FactListAdd',    COUNT(*) FROM FactListAdd
UNION ALL SELECT 'BridgeFilmGenre',COUNT(*) FROM BridgeFilmGenre
UNION ALL SELECT 'BridgeWatchTag', COUNT(*) FROM BridgeWatchTag;
GO

-- Пример 1: брой гледания и средна оценка по месец
-- SELECT d.[year], d.[month], d.month_name,
--        COUNT(*) AS watches, AVG(CAST(f.rating AS DECIMAL(3,2))) AS avg_rating
-- FROM FactWatch f
-- JOIN DimDate d ON d.date_key = f.date_key
-- GROUP BY d.[year], d.[month], d.month_name
-- ORDER BY d.[year], d.[month];

-- Пример 2: средна оценка по жанр (през bridge таблицата)
-- SELECT g.name AS genre, COUNT(*) AS watches,
--        AVG(CAST(f.rating AS DECIMAL(3,2))) AS avg_rating
-- FROM FactWatch f
-- JOIN BridgeFilmGenre b ON b.film_key = f.film_key
-- JOIN DimGenre g ON g.genre_key = b.genre_key
-- GROUP BY g.name
-- ORDER BY avg_rating DESC;

-- Пример 3: гледания по държава на потребителя
-- SELECT u.country, COUNT(*) AS watches
-- FROM FactWatch f
-- JOIN DimUser u ON u.user_key = f.user_key
-- GROUP BY u.country
-- ORDER BY watches DESC;
