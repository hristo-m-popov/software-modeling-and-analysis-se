/* =====================================================================
   Letterboxd - допълнителни примерни данни за LetterboxdDB
   Курсова работа: Софтуерно моделиране и анализ

   Добавя към вече съществуващите данни:
     - 31 филма, 26 режисьори и 14 актьори с роли
     - 30 потребители
     - 450 записа в дневника (тригерът сам маркира повторните гледания)
     - 160 коментара, 20 списъка с филми, следвания и тагове
   После презарежда Data Warehouse (sp_LoadDW), ако LetterboxdDW съществува.

   Пуска се ВЕДНЪЖ, след letterboxd_database.sql.
   Данните се генерират детерминистично, така че резултатът е един и същ
   при всяка нова база.
   ===================================================================== */

USE LetterboxdDB;
GO

/* Помощна функция: добра детерминистична "случайна" стойност (0..16777215)
   от две числа. Ползва се за генерирането на данните по-долу. */
CREATE FUNCTION dbo.fn_Hash (@a INT, @b INT)
RETURNS INT
AS
BEGIN
    RETURN CAST(SUBSTRING(HASHBYTES('MD5', CONCAT(@a, '-', @b)), 1, 3) AS INT);
END;
GO

SET XACT_ABORT ON;

BEGIN TRY
    BEGIN TRANSACTION;

    -- Защита от повторно пускане
    IF EXISTS (SELECT 1 FROM Users WHERE username = N'cinephile_mia')
        THROW 50010, 'Допълнителните данни вече са добавени.', 1;

    /* -------------------------------------------------------------
       Помощна таблица с числа 1..1000
       ------------------------------------------------------------- */
    CREATE TABLE #Nums (n INT PRIMARY KEY);
    INSERT INTO #Nums (n)
    SELECT TOP (1000) ROW_NUMBER() OVER (ORDER BY (SELECT NULL))
    FROM sys.all_objects a CROSS JOIN sys.all_objects b;

    /* -------------------------------------------------------------
       Жанрове и тагове
       ------------------------------------------------------------- */
    INSERT INTO Genre (name) VALUES
     (N'Action'), (N'Adventure'), (N'Romance'), (N'Horror'), (N'Mystery'), (N'Biography');

    INSERT INTO Tag (name) VALUES
     (N'cinematography'), (N'soundtrack'), (N'overrated'), (N'underrated'),
     (N'must-watch'), (N'cult-classic'), (N'tearjerker'), (N'funny');

    /* -------------------------------------------------------------
       Филми
       ------------------------------------------------------------- */
    INSERT INTO Film (title, release_year, runtime_min, [language], description) VALUES
     (N'Fight Club',                         1999, 139, N'English',    N'An insomniac office worker and a soap maker start an underground fight club.'),
     (N'The Matrix',                         1999, 136, N'English',    N'A hacker discovers that reality is a simulation.'),
     (N'Forrest Gump',                       1994, 142, N'English',    N'A kind-hearted man unwittingly takes part in decades of American history.'),
     (N'Goodfellas',                         1990, 145, N'English',    N'The rise and fall of a mob associate in New York.'),
     (N'Interstellar',                       2014, 169, N'English',    N'Explorers travel through a wormhole to find a new home for humanity.'),
     (N'The Dark Knight',                    2008, 152, N'English',    N'Batman faces the Joker, a criminal mastermind who wants chaos in Gotham.'),
     (N'Gladiator',                          2000, 155, N'English',    N'A betrayed Roman general fights his way to revenge in the arena.'),
     (N'Titanic',                            1997, 194, N'English',    N'A love story unfolds aboard the doomed ocean liner.'),
     (N'Joker',                              2019, 122, N'English',    N'A failed comedian slowly descends into violence and madness.'),
     (N'Get Out',                            2017, 104, N'English',    N'A young man visits his girlfriend''s family and uncovers a disturbing secret.'),
     (N'La La Land',                         2016, 128, N'English',    N'A musician and an actress chase their dreams in Los Angeles.'),
     (N'Oldboy',                             2003, 120, N'Korean',     N'A man imprisoned for fifteen years seeks revenge on his captor.'),
     (N'City of God',                        2002, 130, N'Portuguese', N'Two boys take very different paths in a Rio de Janeiro slum.'),
     (N'Pan''s Labyrinth',                   2006, 118, N'Spanish',    N'A girl escapes the horrors of war through a dark fantasy world.'),
     (N'Amadeus',                            1984, 160, N'English',    N'A composer envies the genius of Mozart.'),
     (N'Blade Runner 2049',                  2017, 164, N'English',    N'A young blade runner uncovers a secret that could plunge society into chaos.'),
     (N'Mad Max: Fury Road',                 2015, 120, N'English',    N'In a desert wasteland, a drifter helps a rebel escape a tyrant.'),
     (N'The Shawshank Redemption',           1994, 142, N'English',    N'Two imprisoned men form a lasting friendship and find hope.'),
     (N'Schindler''s List',                  1993, 195, N'English',    N'A businessman saves over a thousand Jews during the Holocaust.'),
     (N'Leon: The Professional',             1994, 110, N'English',    N'A hitman reluctantly takes in a young girl whose family was murdered.'),
     (N'Casablanca',                         1942, 102, N'English',    N'A cynical club owner must choose between love and virtue in wartime Morocco.'),
     (N'Seven Samurai',                      1954, 207, N'Japanese',   N'A village hires seven samurai to defend it against bandits.'),
     (N'Taxi Driver',                        1976, 114, N'English',    N'A lonely veteran drives a taxi through the night streets of New York.'),
     (N'Everything Everywhere All at Once',  2022, 139, N'English',    N'A woman is pulled into a multiverse adventure to save the world.'),
     (N'Oppenheimer',                        2023, 180, N'English',    N'The story of the scientist who led the development of the atomic bomb.'),
     (N'Barbie',                             2023, 114, N'English',    N'Barbie leaves Barbie Land and discovers the real world.'),
     (N'Poor Things',                        2023, 141, N'English',    N'A resurrected young woman discovers the world with boundless curiosity.'),
     (N'The Grand Budapest Hotel',           2014,  99, N'English',    N'A legendary concierge and his lobby boy are caught up in a stolen painting caper.'),
     (N'Mulholland Drive',                   2001, 147, N'English',    N'An aspiring actress and an amnesiac woman search for answers in Hollywood.'),
     (N'Moonlight',                          2016, 111, N'English',    N'A young man grows up through three chapters of his life in Miami.'),
     (N'Her',                                2013, 126, N'English',    N'A lonely writer falls in love with an artificial intelligence.');

    /* -------------------------------------------------------------
       Хора (режисьори и актьори)
       ------------------------------------------------------------- */
    INSERT INTO Person (name, birth_date, country) VALUES
     (N'David Fincher',      '1962-08-28', N'USA'),
     (N'Lana Wachowski',     '1965-06-21', N'USA'),
     (N'Robert Zemeckis',    '1952-05-14', N'USA'),
     (N'Martin Scorsese',    '1942-11-17', N'USA'),
     (N'Ridley Scott',       '1937-11-30', N'United Kingdom'),
     (N'James Cameron',      '1954-08-16', N'Canada'),
     (N'Todd Phillips',      '1970-12-20', N'USA'),
     (N'Jordan Peele',       '1979-02-21', N'USA'),
     (N'Damien Chazelle',    '1985-01-19', N'USA'),
     (N'Park Chan-wook',     '1963-08-23', N'South Korea'),
     (N'Fernando Meirelles', '1955-11-09', N'Brazil'),
     (N'Guillermo del Toro', '1964-10-09', N'Mexico'),
     (N'Milos Forman',       '1932-02-18', N'Czech Republic'),
     (N'George Miller',      '1945-03-03', N'Australia'),
     (N'Frank Darabont',     '1959-01-28', N'France'),
     (N'Steven Spielberg',   '1946-12-18', N'USA'),
     (N'Luc Besson',         '1959-03-18', N'France'),
     (N'Michael Curtiz',     NULL,         N'Hungary'),
     (N'Akira Kurosawa',     '1910-03-23', N'Japan'),
     (N'Wes Anderson',       '1969-05-01', N'USA'),
     (N'David Lynch',        '1946-01-20', N'USA'),
     (N'Barry Jenkins',      '1979-11-19', N'USA'),
     (N'Spike Jonze',        '1969-10-22', N'USA'),
     (N'Greta Gerwig',       '1983-08-04', N'USA'),
     (N'Yorgos Lanthimos',   '1973-09-23', N'Greece'),
     (N'Jean-Pierre Jeunet', '1953-09-03', N'France'),
     (N'Brad Pitt',          '1963-12-18', N'USA'),
     (N'Keanu Reeves',       '1964-09-02', N'Lebanon'),
     (N'Tom Hanks',          '1956-07-09', N'USA'),
     (N'Matthew McConaughey','1969-11-04', N'USA'),
     (N'Christian Bale',     '1974-01-30', N'United Kingdom'),
     (N'Heath Ledger',       '1979-04-04', N'Australia'),
     (N'Russell Crowe',      '1964-04-07', N'New Zealand'),
     (N'Joaquin Phoenix',    '1974-10-28', N'USA'),
     (N'Emma Stone',         '1988-11-06', N'USA'),
     (N'Ryan Gosling',       '1980-11-12', N'Canada'),
     (N'Cillian Murphy',     '1976-05-25', N'Ireland'),
     (N'Margot Robbie',      '1990-07-02', N'Australia'),
     (N'Morgan Freeman',     '1937-06-01', N'USA'),
     (N'Robert De Niro',     '1943-08-17', N'USA');

    /* -------------------------------------------------------------
       Участия във филми (по име, за да не зависим от ID-та)
       ------------------------------------------------------------- */
    CREATE TABLE #Credits (film_title NVARCHAR(200), person_name NVARCHAR(100), role_type NVARCHAR(30), character_name NVARCHAR(100));
    INSERT INTO #Credits VALUES
     (N'Fight Club', N'David Fincher', N'Director', NULL),
     (N'Fight Club', N'Brad Pitt', N'Actor', N'Tyler Durden'),
     (N'The Matrix', N'Lana Wachowski', N'Director', NULL),
     (N'The Matrix', N'Keanu Reeves', N'Actor', N'Neo'),
     (N'Forrest Gump', N'Robert Zemeckis', N'Director', NULL),
     (N'Forrest Gump', N'Tom Hanks', N'Actor', N'Forrest Gump'),
     (N'Goodfellas', N'Martin Scorsese', N'Director', NULL),
     (N'Goodfellas', N'Robert De Niro', N'Actor', N'Jimmy Conway'),
     (N'Interstellar', N'Christopher Nolan', N'Director', NULL),
     (N'Interstellar', N'Matthew McConaughey', N'Actor', N'Cooper'),
     (N'The Dark Knight', N'Christopher Nolan', N'Director', NULL),
     (N'The Dark Knight', N'Christian Bale', N'Actor', N'Bruce Wayne'),
     (N'The Dark Knight', N'Heath Ledger', N'Actor', N'Joker'),
     (N'Gladiator', N'Ridley Scott', N'Director', NULL),
     (N'Gladiator', N'Russell Crowe', N'Actor', N'Maximus'),
     (N'Titanic', N'James Cameron', N'Director', NULL),
     (N'Titanic', N'Leonardo DiCaprio', N'Actor', N'Jack Dawson'),
     (N'Joker', N'Todd Phillips', N'Director', NULL),
     (N'Joker', N'Joaquin Phoenix', N'Actor', N'Arthur Fleck'),
     (N'Get Out', N'Jordan Peele', N'Director', NULL),
     (N'Get Out', N'Jordan Peele', N'Writer', NULL),
     (N'La La Land', N'Damien Chazelle', N'Director', NULL),
     (N'La La Land', N'Ryan Gosling', N'Actor', N'Sebastian'),
     (N'La La Land', N'Emma Stone', N'Actor', N'Mia'),
     (N'Oldboy', N'Park Chan-wook', N'Director', NULL),
     (N'City of God', N'Fernando Meirelles', N'Director', NULL),
     (N'Pan''s Labyrinth', N'Guillermo del Toro', N'Director', NULL),
     (N'Pan''s Labyrinth', N'Guillermo del Toro', N'Writer', NULL),
     (N'Amadeus', N'Milos Forman', N'Director', NULL),
     (N'Blade Runner 2049', N'Denis Villeneuve', N'Director', NULL),
     (N'Blade Runner 2049', N'Ryan Gosling', N'Actor', N'K'),
     (N'Mad Max: Fury Road', N'George Miller', N'Director', NULL),
     (N'The Shawshank Redemption', N'Frank Darabont', N'Director', NULL),
     (N'The Shawshank Redemption', N'Morgan Freeman', N'Actor', N'Red'),
     (N'Schindler''s List', N'Steven Spielberg', N'Director', NULL),
     (N'Leon: The Professional', N'Luc Besson', N'Director', NULL),
     (N'Leon: The Professional', N'Luc Besson', N'Writer', NULL),
     (N'Casablanca', N'Michael Curtiz', N'Director', NULL),
     (N'Seven Samurai', N'Akira Kurosawa', N'Director', NULL),
     (N'Seven Samurai', N'Akira Kurosawa', N'Writer', NULL),
     (N'Taxi Driver', N'Martin Scorsese', N'Director', NULL),
     (N'Taxi Driver', N'Robert De Niro', N'Actor', N'Travis Bickle'),
     (N'Oppenheimer', N'Christopher Nolan', N'Director', NULL),
     (N'Oppenheimer', N'Christopher Nolan', N'Writer', NULL),
     (N'Oppenheimer', N'Cillian Murphy', N'Actor', N'J. Robert Oppenheimer'),
     (N'Barbie', N'Greta Gerwig', N'Director', NULL),
     (N'Barbie', N'Greta Gerwig', N'Writer', NULL),
     (N'Barbie', N'Margot Robbie', N'Actor', N'Barbie'),
     (N'Poor Things', N'Yorgos Lanthimos', N'Director', NULL),
     (N'Poor Things', N'Emma Stone', N'Actor', N'Bella Baxter'),
     (N'The Grand Budapest Hotel', N'Wes Anderson', N'Director', NULL),
     (N'The Grand Budapest Hotel', N'Wes Anderson', N'Writer', NULL),
     (N'Mulholland Drive', N'David Lynch', N'Director', NULL),
     (N'Mulholland Drive', N'David Lynch', N'Writer', NULL),
     (N'Moonlight', N'Barry Jenkins', N'Director', NULL),
     (N'Her', N'Spike Jonze', N'Director', NULL),
     (N'Her', N'Spike Jonze', N'Writer', NULL),
     (N'Her', N'Joaquin Phoenix', N'Actor', N'Theodore Twombly'),
     (N'Whiplash', N'Damien Chazelle', N'Director', NULL),
     (N'Whiplash', N'Damien Chazelle', N'Writer', NULL),
     (N'Amélie', N'Jean-Pierre Jeunet', N'Director', NULL);

    INSERT INTO FilmCredit (film_id, person_id, role_type, character_name)
    SELECT f.film_id, p.person_id, c.role_type, c.character_name
    FROM #Credits c
    INNER JOIN Film   f ON f.title = c.film_title
    INNER JOIN Person p ON p.name  = c.person_name;

    /* -------------------------------------------------------------
       Жанрове на новите филми
       ------------------------------------------------------------- */
    CREATE TABLE #FilmGenres (film_title NVARCHAR(200), genre_name NVARCHAR(50));
    INSERT INTO #FilmGenres VALUES
     (N'Fight Club', N'Drama'), (N'Fight Club', N'Thriller'),
     (N'The Matrix', N'Sci-Fi'), (N'The Matrix', N'Action'),
     (N'Forrest Gump', N'Drama'), (N'Forrest Gump', N'Romance'),
     (N'Goodfellas', N'Crime'), (N'Goodfellas', N'Biography'),
     (N'Interstellar', N'Sci-Fi'), (N'Interstellar', N'Adventure'),
     (N'The Dark Knight', N'Action'), (N'The Dark Knight', N'Crime'),
     (N'Gladiator', N'Action'), (N'Gladiator', N'Drama'),
     (N'Titanic', N'Romance'), (N'Titanic', N'Drama'),
     (N'Joker', N'Crime'), (N'Joker', N'Thriller'),
     (N'Get Out', N'Horror'), (N'Get Out', N'Thriller'),
     (N'La La Land', N'Romance'), (N'La La Land', N'Drama'),
     (N'Oldboy', N'Thriller'), (N'Oldboy', N'Mystery'),
     (N'City of God', N'Crime'), (N'City of God', N'Drama'),
     (N'Pan''s Labyrinth', N'Adventure'), (N'Pan''s Labyrinth', N'Drama'),
     (N'Amadeus', N'Biography'), (N'Amadeus', N'Drama'),
     (N'Blade Runner 2049', N'Sci-Fi'), (N'Blade Runner 2049', N'Mystery'),
     (N'Mad Max: Fury Road', N'Action'), (N'Mad Max: Fury Road', N'Adventure'),
     (N'The Shawshank Redemption', N'Drama'),
     (N'Schindler''s List', N'Biography'), (N'Schindler''s List', N'Drama'),
     (N'Leon: The Professional', N'Action'), (N'Leon: The Professional', N'Crime'),
     (N'Casablanca', N'Romance'), (N'Casablanca', N'Drama'),
     (N'Seven Samurai', N'Action'), (N'Seven Samurai', N'Adventure'),
     (N'Taxi Driver', N'Crime'), (N'Taxi Driver', N'Drama'),
     (N'Everything Everywhere All at Once', N'Sci-Fi'), (N'Everything Everywhere All at Once', N'Comedy'),
     (N'Oppenheimer', N'Biography'), (N'Oppenheimer', N'Drama'),
     (N'Barbie', N'Comedy'), (N'Barbie', N'Adventure'),
     (N'Poor Things', N'Comedy'), (N'Poor Things', N'Drama'),
     (N'The Grand Budapest Hotel', N'Comedy'), (N'The Grand Budapest Hotel', N'Mystery'),
     (N'Mulholland Drive', N'Mystery'), (N'Mulholland Drive', N'Thriller'),
     (N'Moonlight', N'Drama'),
     (N'Her', N'Romance'), (N'Her', N'Sci-Fi');

    INSERT INTO FilmGenre (film_id, genre_id)
    SELECT f.film_id, g.genre_id
    FROM #FilmGenres fg
    INNER JOIN Film  f ON f.title = fg.film_title
    INNER JOIN Genre g ON g.name  = fg.genre_name;

    /* -------------------------------------------------------------
       Потребители
       ------------------------------------------------------------- */
    INSERT INTO Users (username, email, country, registered_at, is_pro) VALUES
     (N'cinephile_mia', N'mia@example.com',     N'United Kingdom', '2026-01-10', 1),
     (N'leo_films',     N'leo@example.com',     N'Germany',        '2026-01-24', 0),
     (N'anna_b',        N'anna_b@example.com',  N'Bulgaria',       '2026-02-05', 0),
     (N'petar_g',       N'petar@example.com',   N'Bulgaria',       '2026-02-14', 0),
     (N'elena_m',       N'elena@example.com',   N'Greece',         '2026-02-28', 1),
     (N'marco_r',       N'marco@example.com',   N'Italy',          '2026-03-07', 0),
     (N'claire_d',      N'claire@example.com',  N'France',         '2026-03-19', 0),
     (N'diego_s',       N'diego@example.com',   N'Spain',          '2026-03-30', 0),
     (N'yuki_t',        N'yuki@example.com',    N'Japan',          '2026-04-08', 1),
     (N'lucas_b',       N'lucas@example.com',   N'Brazil',         '2026-04-17', 0),
     (N'emma_w',        N'emma@example.com',    N'Australia',      '2026-04-26', 0),
     (N'noah_k',        N'noah@example.com',    N'Canada',         '2026-05-03', 0),
     (N'olivia_h',      N'olivia@example.com',  N'USA',            '2026-05-12', 1),
     (N'ivan_p',        N'ivan@example.com',    N'Bulgaria',       '2026-05-20', 0),
     (N'sara_n',        N'sara@example.com',    N'Netherlands',    '2026-05-29', 0),
     (N'tomasz_w',      N'tomasz@example.com',  N'Poland',         '2026-06-06', 0),
     (N'radu_i',        N'radu@example.com',    N'Romania',        '2026-06-14', 0),
     (N'julia_f',       N'julia@example.com',   N'Germany',        '2026-06-22', 1),
     (N'kevin_o',       N'kevin@example.com',   N'USA',            '2026-07-01', 0),
     (N'amelie_r',      N'amelie@example.com',  N'France',         '2026-07-09', 0),
     (N'david_c',       N'david@example.com',   N'United Kingdom', '2026-07-17', 0),
     (N'lina_a',        N'lina@example.com',    N'Spain',          '2026-07-25', 0),
     (N'georgi_d',      N'georgi@example.com',  N'Bulgaria',       '2026-08-02', 1),
     (N'vera_s',        N'vera@example.com',    N'Bulgaria',       '2026-08-10', 0),
     (N'max_l',         N'max@example.com',     N'Germany',        '2026-08-18', 0),
     (N'nora_j',        N'nora@example.com',    N'Canada',         '2026-08-26', 0),
     (N'oscar_v',       N'oscar@example.com',   N'Netherlands',    '2026-09-03', 0),
     (N'hana_k',        N'hana@example.com',    N'Japan',          '2026-09-10', 0),
     (N'ben_t',         N'ben@example.com',     N'Australia',      '2026-09-15', 0),
     (N'zoe_m',         N'zoe@example.com',     N'USA',            '2026-09-20', 1);

    DECLARE @userCount INT = (SELECT COUNT(*) FROM Users);
    DECLARE @filmCount INT = (SELECT COUNT(*) FROM Film);
    DECLARE @tagCount  INT = (SELECT COUNT(*) FROM Tag);

    /* -------------------------------------------------------------
       Записи в дневника (450)
       - потребителят гледа след датата на регистрацията си
       - оценките зависят от филма (някои филми са по-харесвани)
       - тригерът trg_DiaryEntry_SetRewatch маркира повторните гледания
       ------------------------------------------------------------- */
    INSERT INTO DiaryEntry (user_id, film_id, watched_date, rating, review_text)
    SELECT u.user_id,
           f.film_id,
           DATEADD(DAY,
                   dbo.fn_Hash(n.n, 3) % (DATEDIFF(DAY, CAST(u.registered_at AS DATE), '2026-11-15') + 1),
                   CAST(u.registered_at AS DATE)) AS watched_date,
           CASE WHEN dbo.fn_Hash(n.n, 5) % 10 = 0 THEN NULL
                ELSE CAST((4
                           + ((dbo.fn_Hash(n.n, 6) % 10 + dbo.fn_Hash(n.n, 7) % 10) / 4)
                           + f.film_id % 3
                           - CASE WHEN f.film_id % 7 = 0 THEN 2 ELSE 0 END) / 2.0 AS DECIMAL(2,1))
           END AS rating,
           CASE WHEN dbo.fn_Hash(n.n, 8) % 4 = 0
                THEN CASE dbo.fn_Hash(n.n, 9) % 8
                       WHEN 0 THEN N'Great pacing and a superb cast.'
                       WHEN 1 THEN N'Visually stunning, but a bit long.'
                       WHEN 2 THEN N'Instant favourite.'
                       WHEN 3 THEN N'Not what I expected, in a good way.'
                       WHEN 4 THEN N'Overhyped, honestly.'
                       WHEN 5 THEN N'The soundtrack carries the whole film.'
                       WHEN 6 THEN N'A true classic that still holds up.'
                       ELSE N'Watched it with friends - even better that way.'
                     END
                ELSE NULL
           END AS review_text
    FROM #Nums n
    INNER JOIN Users u ON u.user_id = 1 + dbo.fn_Hash(n.n, 1) % @userCount
    INNER JOIN Film  f ON f.film_id = 1 + dbo.fn_Hash(n.n, 2) % @filmCount
    WHERE n.n <= 450
    ORDER BY watched_date;

    DECLARE @entryCount INT = (SELECT COUNT(*) FROM DiaryEntry);

    /* -------------------------------------------------------------
       Коментари (160)
       ------------------------------------------------------------- */
    INSERT INTO Comment (user_id, entry_id, comment_text, created_at)
    SELECT u.user_id,
           d.entry_id,
           CASE dbo.fn_Hash(n.n, 23) % 8
               WHEN 0 THEN N'Totally agree!'
               WHEN 1 THEN N'I had a very different take on this one.'
               WHEN 2 THEN N'Great review, adding it to my watchlist.'
               WHEN 3 THEN N'One of my favourites too.'
               WHEN 4 THEN N'Need to rewatch this soon.'
               WHEN 5 THEN N'Hard disagree, but well written.'
               WHEN 6 THEN N'Classic.'
               ELSE N'The ending still gets me.'
           END,
           DATEADD(HOUR, 1 + dbo.fn_Hash(n.n, 24) % 500, CAST(d.watched_date AS DATETIME))
    FROM #Nums n
    INNER JOIN Users u      ON u.user_id  = 1 + dbo.fn_Hash(n.n, 21) % @userCount
    INNER JOIN DiaryEntry d ON d.entry_id = 1 + dbo.fn_Hash(n.n, 22) % @entryCount
    WHERE n.n <= 160;

    /* -------------------------------------------------------------
       Списъци (20) и филми в тях
       ------------------------------------------------------------- */
    CREATE TABLE #ListSeed (id INT PRIMARY KEY, title NVARCHAR(150), descr NVARCHAR(500));
    INSERT INTO #ListSeed VALUES
     (1,  N'Weekend Watchlist',      N'Films for a lazy weekend'),
     (2,  N'Mind-bending films',     N'Movies that mess with your head'),
     (3,  N'Comfort movies',         N'Rewatchable and cosy'),
     (4,  N'Best directors',         N'A tribute to great filmmakers'),
     (5,  N'Hidden gems',            N'Underrated picks'),
     (6,  N'Oscar favourites',       N'Awarded and acclaimed'),
     (7,  N'Rainy day picks',        N'Best watched under a blanket'),
     (8,  N'Foreign favourites',     N'Cinema from around the world'),
     (9,  N'Date night',             N'Safe bets for two'),
     (10, N'Cult classics',          N'Loved by a loyal audience'),
     (11, N'Sci-Fi essentials',      N'The best of the genre'),
     (12, N'Crime stories',          N'Gangsters, cops and criminals'),
     (13, N'Feel-good films',        N'Guaranteed smiles'),
     (14, N'Long epics',             N'Clear your evening'),
     (15, N'90s nostalgia',          N'Films from my childhood'),
     (16, N'Under two hours',        N'Short and sharp'),
     (17, N'My all-time top',        N'Personal favourites'),
     (18, N'To rewatch',             N'Worth a second viewing'),
     (19, N'Film school',            N'Essential viewing'),
     (20, N'Late-night thrillers',   N'Not for the faint-hearted');

    INSERT INTO FilmList (user_id, title, description, is_public, created_at)
    SELECT 1 + dbo.fn_Hash(s.id, 11) % @userCount,
           s.title,
           s.descr,
           CASE WHEN dbo.fn_Hash(s.id, 12) % 4 = 0 THEN 0 ELSE 1 END,
           DATEADD(DAY, dbo.fn_Hash(s.id, 13) % 250, CAST('2026-03-01' AS DATETIME))
    FROM #ListSeed s
    ORDER BY s.id;

    -- По 8 различни филма във всеки нов списък (стъпка 5 по модул броя филми)
    INSERT INTO ListItem (list_id, film_id, position, added_at)
    SELECT fl.list_id,
           1 + ((fl.list_id * 7 + j.n * 5) % @filmCount),
           j.n,
           DATEADD(DAY, dbo.fn_Hash(fl.list_id, j.n) % 30, fl.created_at)
    FROM FilmList fl
    CROSS JOIN #Nums j
    WHERE fl.list_id > 3 AND j.n <= 8;

    /* -------------------------------------------------------------
       Тагове към записи (около 150)
       ------------------------------------------------------------- */
    INSERT INTO EntryTag (entry_id, tag_id)
    SELECT DISTINCT
           1 + dbo.fn_Hash(n.n, 31) % @entryCount,
           1 + dbo.fn_Hash(n.n, 32) % @tagCount
    FROM #Nums n
    WHERE n.n <= 180
      AND NOT EXISTS (
          SELECT 1 FROM EntryTag x
          WHERE x.entry_id = 1 + dbo.fn_Hash(n.n, 31) % @entryCount
            AND x.tag_id   = 1 + dbo.fn_Hash(n.n, 32) % @tagCount);

    /* -------------------------------------------------------------
       Следвания (около 200)
       ------------------------------------------------------------- */
    INSERT INTO Follow (follower_id, followed_id)
    SELECT DISTINCT
           1 + dbo.fn_Hash(n.n, 41) % @userCount,
           1 + dbo.fn_Hash(n.n, 42) % @userCount
    FROM #Nums n
    WHERE n.n <= 220
      AND (1 + dbo.fn_Hash(n.n, 41) % @userCount) <> (1 + dbo.fn_Hash(n.n, 42) % @userCount)
      AND NOT EXISTS (
          SELECT 1 FROM Follow x
          WHERE x.follower_id = 1 + dbo.fn_Hash(n.n, 41) % @userCount
            AND x.followed_id = 1 + dbo.fn_Hash(n.n, 42) % @userCount);

    DROP TABLE #Credits;
    DROP TABLE #FilmGenres;
    DROP TABLE #ListSeed;
    DROP TABLE #Nums;

    COMMIT TRANSACTION;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
    THROW;
END CATCH;
GO

/* =====================================================================
   Презареждане на Data Warehouse (ако съществува)
   ===================================================================== */
IF DB_ID('LetterboxdDW') IS NOT NULL
    EXEC LetterboxdDW.dbo.sp_LoadDW;
GO

/* =====================================================================
   Проверка
   ===================================================================== */
SELECT 'Users'      AS tbl, COUNT(*) AS cnt FROM Users
UNION ALL SELECT 'Film',        COUNT(*) FROM Film
UNION ALL SELECT 'Person',      COUNT(*) FROM Person
UNION ALL SELECT 'Genre',       COUNT(*) FROM Genre
UNION ALL SELECT 'Tag',         COUNT(*) FROM Tag
UNION ALL SELECT 'DiaryEntry',  COUNT(*) FROM DiaryEntry
UNION ALL SELECT 'Comment',     COUNT(*) FROM Comment
UNION ALL SELECT 'FilmList',    COUNT(*) FROM FilmList
UNION ALL SELECT 'ListItem',    COUNT(*) FROM ListItem
UNION ALL SELECT 'FilmCredit',  COUNT(*) FROM FilmCredit
UNION ALL SELECT 'FilmGenre',   COUNT(*) FROM FilmGenre
UNION ALL SELECT 'EntryTag',    COUNT(*) FROM EntryTag
UNION ALL SELECT 'Follow',      COUNT(*) FROM Follow;
GO

-- Колко записа са маркирани като повторно гледане (от тригера)
SELECT COUNT(*) AS rewatches FROM DiaryEntry WHERE is_rewatch = 1;
GO
