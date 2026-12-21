// Importante: caminhos usam file:///...
// Ao usar o Neo4j Aura, substituir este file:/// pela URL raw da pasta data/

// =====================================================================
// 1. CONSTRAINTS DE UNICIDADE (E ÍNDICES AUTOMÁTICOS)
// =====================================================================
CREATE CONSTRAINT user_id_unique IF NOT EXISTS
FOR (u:User) REQUIRE u.id IS UNIQUE;

CREATE CONSTRAINT music_id_unique IF NOT EXISTS
FOR (m:Music) REQUIRE m.id IS UNIQUE;

CREATE CONSTRAINT album_id_unique IF NOT EXISTS
FOR (a:Album) REQUIRE a.id IS UNIQUE;

CREATE CONSTRAINT artist_id_unique IF NOT EXISTS
FOR (ar:Artist) REQUIRE ar.id IS UNIQUE;

CREATE CONSTRAINT genre_name_unique IF NOT EXISTS
FOR (g:Genre) REQUIRE g.name IS UNIQUE;


// =====================================================================
// 2. CARGA DOS NÓS (MERGE pela chave primária + SET nas propriedades)
// =====================================================================

// 2.1 Genres
LOAD CSV WITH HEADERS FROM 'file:///genres.csv' AS row
MERGE (g:Genre {name: row.name});

// 2.2 Artists
LOAD CSV WITH HEADERS FROM 'file:///artists.csv' AS row
MERGE (ar:Artist {id: row.id})
SET ar.name = row.name;

// 2.3 Albums + Relacionamento (:Artist)-[:RELEASED]->(:Album)
LOAD CSV WITH HEADERS FROM 'file:///albums.csv' AS row
MERGE (a:Album {id: row.id})
SET a.title = row.title,
    a.release_year = toInteger(row.release_year)
WITH a, row
MATCH (ar:Artist {id: row.artist_id})
MERGE (ar)-[:RELEASED]->(a);

// 2.4 Musics + Relacionamentos (:Artist)-[:PERFORMED]->(:Music),
//     (:Album)-[:CONTAINS]->(:Music) e (:Music)-[:BELONGS_TO]->(:Genre)
LOAD CSV WITH HEADERS FROM 'file:///musics.csv' AS row
MERGE (m:Music {id: row.id})
SET m.title = row.title,
    m.duration = toInteger(row.duration),
    m.release_year = toInteger(row.release_year)
WITH m, row
MATCH (ar:Artist {id: row.artist_id})
MATCH (a:Album {id: row.album_id})
MATCH (g:Genre {name: row.genre})
MERGE (ar)-[:PERFORMED]->(m)
MERGE (a)-[:CONTAINS]->(m)
MERGE (m)-[:BELONGS_TO]->(g);

// 2.5 Users
LOAD CSV WITH HEADERS FROM 'file:///users.csv' AS row
MERGE (u:User {id: row.id})
SET u.name = row.name,
    u.age = toInteger(row.age),
    u.country = row.country;


// =====================================================================
// 3. CARGA DOS RELACIONAMENTOS DE INTERAÇÃO (com propriedades)
// =====================================================================

// 3.1 LISTENED (:User)-[:LISTENED {play_count, last_listened}]->(:Music)
LOAD CSV WITH HEADERS FROM 'file:///listened.csv' AS row
MATCH (u:User {id: row.user_id})
MATCH (m:Music {id: row.music_id})
MERGE (u)-[r:LISTENED]->(m)
SET r.play_count = toInteger(row.play_count),
    r.last_listened = date(row.last_listened);

// 3.2 LIKED (:User)-[:LIKED {rating, timestamp}]->(:Music)
LOAD CSV WITH HEADERS FROM 'file:///liked.csv' AS row
MATCH (u:User {id: row.user_id})
MATCH (m:Music {id: row.music_id})
MERGE (u)-[r:LIKED]->(m)
SET r.rating = toInteger(row.rating),
    r.timestamp = date(row.timestamp);

// 3.3 FOLLOWS (:User)-[:FOLLOWS {since}]->(:Artist)
LOAD CSV WITH HEADERS FROM 'file:///follows.csv' AS row
MATCH (u:User {id: row.user_id})
MATCH (ar:Artist {id: row.artist_id})
MERGE (u)-[r:FOLLOWS]->(ar)
SET r.since = date(row.since);


// =====================================================================
// 4. VALIDAÇÃO RÁPIDA DO GRAFO
// =====================================================================
// Conferindo o esquema visual no Browser:
CALL db.schema.visualization();
