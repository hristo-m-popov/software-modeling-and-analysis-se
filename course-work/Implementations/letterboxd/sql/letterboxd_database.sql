/* =====================================================================
   Letterboxd database - MS SQL Server
   Курсова работа: Софтуерно моделиране и анализ
   Съдържа: таблици, примерни данни, функция, тригер, съхранени процедури

   Как се пуска: отвори файла в SQL Server Management Studio (SSMS)
   и натисни Execute (F5). Скриптът е предвиден за еднократно пускане
   върху нова база. За да го пуснеш отново, първо изтрий базата:
       USE master; DROP DATABASE LetterboxdDB;
   ===================================================================== */

IF DB_ID('LetterboxdDB') IS NULL
    CREATE DATABASE LetterboxdDB;
GO

USE LetterboxdDB;
GO

/* =====================================================================
   1. ТАБЛИЦИ
   ===================================================================== */

-- Основни таблици (обекти от концептуалния модел)

CREATE TABLE Users (
    user_id        INT IDENTITY(1,1) PRIMARY KEY,
    username       NVARCHAR(50)  NOT NULL UNIQUE,
    email          NVARCHAR(100) NOT NULL UNIQUE,
    country        NVARCHAR(50)  NULL,
    registered_at  DATETIME      NOT NULL DEFAULT GETDATE(),
    is_pro         BIT           NOT NULL DEFAULT 0
);

CREATE TABLE Film (
    film_id        INT IDENTITY(1,1) PRIMARY KEY,
    title          NVARCHAR(200) NOT NULL,
    release_year   INT           NULL CHECK (release_year BETWEEN 1888 AND 2100),
    runtime_min    INT           NULL CHECK (runtime_min > 0),
    [language]     NVARCHAR(50)  NULL,
    description    NVARCHAR(1000) NULL
);

CREATE TABLE Person (
    person_id      INT IDENTITY(1,1) PRIMARY KEY,
    name           NVARCHAR(100) NOT NULL,
    birth_date     DATE          NULL,
    country        NVARCHAR(50)  NULL
);

CREATE TABLE Genre (
    genre_id       INT IDENTITY(1,1) PRIMARY KEY,
    name           NVARCHAR(50)  NOT NULL UNIQUE
);

CREATE TABLE Tag (
    tag_id         INT IDENTITY(1,1) PRIMARY KEY,
    name           NVARCHAR(50)  NOT NULL UNIQUE
);

CREATE TABLE DiaryEntry (
    entry_id       INT IDENTITY(1,1) PRIMARY KEY,
    user_id        INT           NOT NULL,
    film_id        INT           NOT NULL,
    watched_date   DATE          NOT NULL,
    rating         DECIMAL(2,1)  NULL CHECK (rating BETWEEN 0.5 AND 5.0),
    review_text    NVARCHAR(2000) NULL,
    is_rewatch     BIT           NOT NULL DEFAULT 0,
    CONSTRAINT FK_DiaryEntry_User FOREIGN KEY (user_id) REFERENCES Users(user_id),
    CONSTRAINT FK_DiaryEntry_Film FOREIGN KEY (film_id) REFERENCES Film(film_id)
);

CREATE TABLE Comment (
    comment_id     INT IDENTITY(1,1) PRIMARY KEY,
    user_id        INT           NOT NULL,
    entry_id       INT           NOT NULL,
    comment_text   NVARCHAR(1000) NOT NULL,
    created_at     DATETIME      NOT NULL DEFAULT GETDATE(),
    CONSTRAINT FK_Comment_User  FOREIGN KEY (user_id)  REFERENCES Users(user_id),
    CONSTRAINT FK_Comment_Entry FOREIGN KEY (entry_id) REFERENCES DiaryEntry(entry_id)
);

CREATE TABLE FilmList (
    list_id        INT IDENTITY(1,1) PRIMARY KEY,
    user_id        INT           NOT NULL,
    title          NVARCHAR(150) NOT NULL,
    description    NVARCHAR(500) NULL,
    is_public      BIT           NOT NULL DEFAULT 1,
    created_at     DATETIME      NOT NULL DEFAULT GETDATE(),
    CONSTRAINT FK_FilmList_User FOREIGN KEY (user_id) REFERENCES Users(user_id)
);

-- Междинни таблици (от M:N връзките)

CREATE TABLE ListItem (
    list_id        INT           NOT NULL,
    film_id        INT           NOT NULL,
    position       INT           NULL,
    added_at       DATETIME      NOT NULL DEFAULT GETDATE(),
    CONSTRAINT PK_ListItem PRIMARY KEY (list_id, film_id),
    CONSTRAINT FK_ListItem_List FOREIGN KEY (list_id) REFERENCES FilmList(list_id) ON DELETE CASCADE,
    CONSTRAINT FK_ListItem_Film FOREIGN KEY (film_id) REFERENCES Film(film_id) ON DELETE CASCADE
);

CREATE TABLE FilmCredit (
    film_id        INT           NOT NULL,
    person_id      INT           NOT NULL,
    role_type      NVARCHAR(30)  NOT NULL,   -- Director, Actor, Writer ...
    character_name NVARCHAR(100) NULL,
    CONSTRAINT PK_FilmCredit PRIMARY KEY (film_id, person_id, role_type),
    CONSTRAINT FK_FilmCredit_Film   FOREIGN KEY (film_id)   REFERENCES Film(film_id)     ON DELETE CASCADE,
    CONSTRAINT FK_FilmCredit_Person FOREIGN KEY (person_id) REFERENCES Person(person_id) ON DELETE CASCADE
);

CREATE TABLE FilmGenre (
    film_id        INT           NOT NULL,
    genre_id       INT           NOT NULL,
    CONSTRAINT PK_FilmGenre PRIMARY KEY (film_id, genre_id),
    CONSTRAINT FK_FilmGenre_Film  FOREIGN KEY (film_id)  REFERENCES Film(film_id)   ON DELETE CASCADE,
    CONSTRAINT FK_FilmGenre_Genre FOREIGN KEY (genre_id) REFERENCES Genre(genre_id) ON DELETE CASCADE
);

CREATE TABLE EntryTag (
    entry_id       INT           NOT NULL,
    tag_id         INT           NOT NULL,
    CONSTRAINT PK_EntryTag PRIMARY KEY (entry_id, tag_id),
    CONSTRAINT FK_EntryTag_Entry FOREIGN KEY (entry_id) REFERENCES DiaryEntry(entry_id) ON DELETE CASCADE,
    CONSTRAINT FK_EntryTag_Tag   FOREIGN KEY (tag_id)   REFERENCES Tag(tag_id)          ON DELETE CASCADE
);

CREATE TABLE Follow (
    follower_id    INT           NOT NULL,
    followed_id    INT           NOT NULL,
    CONSTRAINT PK_Follow PRIMARY KEY (follower_id, followed_id),
    CONSTRAINT FK_Follow_Follower FOREIGN KEY (follower_id) REFERENCES Users(user_id),
    CONSTRAINT FK_Follow_Followed FOREIGN KEY (followed_id) REFERENCES Users(user_id),
    CONSTRAINT CK_Follow_NotSelf CHECK (follower_id <> followed_id)
);
GO

/* =====================================================================
   2. ФУНКЦИЯ
   Връща средната оценка на филм (NULL, ако няма оценки).
   ===================================================================== */

CREATE FUNCTION dbo.fn_FilmAverageRating (@film_id INT)
RETURNS DECIMAL(3,2)
AS
BEGIN
    DECLARE @avg DECIMAL(3,2);

    SELECT @avg = AVG(CAST(rating AS DECIMAL(3,2)))
    FROM DiaryEntry
    WHERE film_id = @film_id AND rating IS NOT NULL;

    RETURN @avg;
END;
GO

/* =====================================================================
   3. ТРИГЕР
   След добавяне на запис в дневника: ако същият потребител вече е
   гледал този филм, записът се маркира автоматично като повторно
   гледане (is_rewatch = 1).
   ===================================================================== */

CREATE TRIGGER trg_DiaryEntry_SetRewatch
ON DiaryEntry
AFTER INSERT
AS
BEGIN
    SET NOCOUNT ON;

    UPDATE d
    SET d.is_rewatch = 1
    FROM DiaryEntry d
    INNER JOIN inserted i ON d.entry_id = i.entry_id
    WHERE EXISTS (
        SELECT 1
        FROM DiaryEntry p
        WHERE p.user_id  = i.user_id
          AND p.film_id  = i.film_id
          AND p.entry_id < i.entry_id
    );
END;
GO

/* =====================================================================
   4. СЪХРАНЕНИ ПРОЦЕДУРИ
   ===================================================================== */

-- 4.1 Добавя запис в дневника, след като провери входните данни.
CREATE PROCEDURE sp_AddDiaryEntry
    @user_id      INT,
    @film_id      INT,
    @watched_date DATE,
    @rating       DECIMAL(2,1) = NULL,
    @review_text  NVARCHAR(2000) = NULL
AS
BEGIN
    SET NOCOUNT ON;

    IF NOT EXISTS (SELECT 1 FROM Users WHERE user_id = @user_id)
        THROW 50001, 'Потребителят не съществува.', 1;

    IF NOT EXISTS (SELECT 1 FROM Film WHERE film_id = @film_id)
        THROW 50002, 'Филмът не съществува.', 1;

    IF @rating IS NOT NULL AND (@rating < 0.5 OR @rating > 5.0)
        THROW 50003, 'Оценката трябва да е между 0.5 и 5.0.', 1;

    INSERT INTO DiaryEntry (user_id, film_id, watched_date, rating, review_text)
    VALUES (@user_id, @film_id, @watched_date, @rating, @review_text);

    -- Връща новия запис (вече с is_rewatch, зададен от тригера)
    SELECT *
    FROM DiaryEntry
    WHERE entry_id = SCOPE_IDENTITY();
END;
GO

-- 4.2 Топ филми по средна оценка (използва функцията).
CREATE PROCEDURE sp_GetTopFilms
    @min_entries INT = 1
AS
BEGIN
    SET NOCOUNT ON;

    SELECT TOP 10
           f.title,
           f.release_year,
           COUNT(d.entry_id)              AS watch_count,
           dbo.fn_FilmAverageRating(f.film_id) AS avg_rating
    FROM Film f
    INNER JOIN DiaryEntry d ON d.film_id = f.film_id
    GROUP BY f.film_id, f.title, f.release_year
    HAVING COUNT(d.entry_id) >= @min_entries
    ORDER BY avg_rating DESC, watch_count DESC;
END;
GO

/* =====================================================================
   5. ПРИМЕРНИ ДАННИ
   (Редът има значение, защото ID-тата се генерират автоматично.)
   ===================================================================== */

INSERT INTO Users (username, email, country, registered_at, is_pro) VALUES
 (N'ico',      N'ico@example.com',    N'Bulgaria', '2026-01-15', 1),
 (N'maria_k',  N'maria@example.com',  N'Bulgaria', '2026-02-03', 0),
 (N'alex_dev', N'alex@example.com',   N'Germany',  '2026-02-20', 0),
 (N'sofia',    N'sofia@example.com',  N'Italy',    '2026-03-11', 1),
 (N'john_m',   N'john@example.com',   N'USA',      '2026-04-02', 0),
 (N'nina',     N'nina@example.com',   N'Bulgaria', '2026-05-09', 0);

INSERT INTO Film (title, release_year, runtime_min, [language], description) VALUES
 (N'Parasite',      2019, 132, N'Korean',   N'A poor family schemes its way into the lives of a wealthy household.'),
 (N'Inception',     2010, 148, N'English',  N'A thief enters dreams to plant an idea in a target''s mind.'),
 (N'The Godfather', 1972, 175, N'English',  N'The aging patriarch of a crime dynasty hands control to his reluctant son.'),
 (N'Spirited Away', 2001, 125, N'Japanese', N'A girl wanders into a world of spirits and must save her parents.'),
 (N'Pulp Fiction',  1994, 154, N'English',  N'Interwoven stories of criminals in Los Angeles.'),
 (N'Amélie',        2001, 122, N'French',   N'A shy waitress secretly improves the lives of those around her.'),
 (N'Whiplash',      2014, 106, N'English',  N'A young drummer is pushed to the limit by a ruthless teacher.'),
 (N'Dune',          2021, 155, N'English',  N'A noble heir travels to a desert planet to secure his family''s future.');

INSERT INTO Person (name, birth_date, country) VALUES
 (N'Bong Joon-ho',        '1969-09-14', N'South Korea'),
 (N'Christopher Nolan',   '1970-07-30', N'United Kingdom'),
 (N'Leonardo DiCaprio',   '1974-11-11', N'USA'),
 (N'Francis Ford Coppola','1939-04-07', N'USA'),
 (N'Al Pacino',           '1940-04-25', N'USA'),
 (N'Hayao Miyazaki',      '1941-01-05', N'Japan'),
 (N'Quentin Tarantino',   '1963-03-27', N'USA'),
 (N'Timothée Chalamet',   '1995-12-27', N'USA'),
 (N'Song Kang-ho',        '1967-01-17', N'South Korea'),
 (N'Marlon Brando',       '1924-04-03', N'USA'),
 (N'Denis Villeneuve',    '1967-10-03', N'Canada');

INSERT INTO Genre (name) VALUES
 (N'Drama'), (N'Thriller'), (N'Sci-Fi'), (N'Crime'), (N'Animation'), (N'Comedy');

INSERT INTO Tag (name) VALUES
 (N'masterpiece'), (N'rewatch-worthy'), (N'mind-bending'), (N'feel-good');

-- Записи в дневника (запис 12 е повторно гледане - тригерът ще го маркира)
INSERT INTO DiaryEntry (user_id, film_id, watched_date, rating, review_text) VALUES
 (1, 1, '2026-10-02', 5.0, N'Brilliant social thriller.'),
 (1, 2, '2026-10-05', 4.5, NULL),
 (1, 8, '2026-10-20', 4.0, N'Stunning visuals.'),
 (2, 1, '2026-10-03', 4.5, N'Loved the twist.'),
 (2, 4, '2026-10-10', 5.0, N'A masterpiece of animation.'),
 (3, 3, '2026-10-12', 5.0, N'The best crime film ever.'),
 (3, 5, '2026-10-15', 4.5, NULL),
 (4, 6, '2026-10-18', 4.0, N'Charming and colourful.'),
 (5, 7, '2026-10-22', 5.0, N'Intense from start to finish.'),
 (5, 2, '2026-10-25', 4.0, NULL),
 (6, 1, '2026-11-01', 4.0, NULL),
 (1, 1, '2026-11-08', 5.0, N'Even better the second time.'),
 (6, 4, '2026-11-05', 4.5, N'Beautiful.');

INSERT INTO Comment (user_id, entry_id, comment_text) VALUES
 (2, 1, N'Totally agree!'),
 (3, 1, N'One of my favourites too.'),
 (1, 5, N'Need to watch this again.'),
 (4, 6, N'Classic.'),
 (1, 9, N'Great pick!'),
 (6, 12, N'Rewatching it soon.');

INSERT INTO FilmList (user_id, title, description, is_public) VALUES
 (1, N'Best of 2026',        N'Films I loved this year', 1),
 (2, N'Studio Ghibli Night', N'Cosy anime picks',        1),
 (3, N'Crime classics',      N'Gangster and crime films', 0);

INSERT INTO ListItem (list_id, film_id, position) VALUES
 (1, 1, 1), (1, 2, 2), (1, 8, 3),
 (2, 4, 1),
 (3, 3, 1), (3, 5, 2);

INSERT INTO FilmCredit (film_id, person_id, role_type, character_name) VALUES
 (1, 1,  N'Director', NULL),
 (1, 9,  N'Actor',    N'Kim Ki-taek'),
 (2, 2,  N'Director', NULL),
 (2, 2,  N'Writer',   NULL),
 (2, 3,  N'Actor',    N'Dom Cobb'),
 (3, 4,  N'Director', NULL),
 (3, 5,  N'Actor',    N'Michael Corleone'),
 (3, 10, N'Actor',    N'Vito Corleone'),
 (4, 6,  N'Director', NULL),
 (5, 7,  N'Director', NULL),
 (5, 7,  N'Writer',   NULL),
 (8, 11, N'Director', NULL),
 (8, 8,  N'Actor',    N'Paul Atreides');

INSERT INTO FilmGenre (film_id, genre_id) VALUES
 (1, 1), (1, 2),
 (2, 3), (2, 2),
 (3, 1), (3, 4),
 (4, 5),
 (5, 4), (5, 1),
 (6, 6), (6, 1),
 (7, 1),
 (8, 3), (8, 1);

INSERT INTO EntryTag (entry_id, tag_id) VALUES
 (1, 1), (2, 3), (5, 1), (6, 1), (8, 4), (12, 2);

INSERT INTO Follow (follower_id, followed_id) VALUES
 (1, 2), (1, 3), (2, 1), (3, 1), (4, 1), (5, 1);
GO

/* =====================================================================
   6. ТЕСТОВИ ЗАЯВКИ (пускай ги една по една, за да видиш резултата)
   ===================================================================== */

-- Проверка на данните
SELECT * FROM Users;
SELECT * FROM DiaryEntry;               -- запис 12 трябва да има is_rewatch = 1 (тригер)

-- Функция
-- SELECT title, dbo.fn_FilmAverageRating(film_id) AS avg_rating FROM Film;

-- Процедура: добавяне на запис (потребител 4 гледа Parasite)
-- EXEC sp_AddDiaryEntry @user_id = 4, @film_id = 1, @watched_date = '2026-11-15', @rating = 4.5, @review_text = N'Great film!';

-- Процедура: втори път същият филм -> тригерът го маркира като повторно гледане
-- EXEC sp_AddDiaryEntry @user_id = 4, @film_id = 1, @watched_date = '2026-11-16', @rating = 5.0;

-- Процедура: грешка при невалидна оценка
-- EXEC sp_AddDiaryEntry @user_id = 1, @film_id = 1, @watched_date = '2026-11-16', @rating = 9;

-- Топ филми
-- EXEC sp_GetTopFilms @min_entries = 2;
