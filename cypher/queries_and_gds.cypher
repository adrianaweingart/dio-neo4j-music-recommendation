// =====================================================================
// QUERIES DE RECOMENDAÇÃO, ENGAJAMENTO E ANÁLISE (CYPHER PURO)
// =====================================================================

// 1. Filtragem Colaborativa (query_collaborative.png)
// "Quais músicas os usuários que curtiram as mesmas faixas que eu também escutaram?"
MATCH (u:User {name: 'Lucas'})-[:LIKED]->(m:Music)<-[:LIKED]-(peer:User)-[l:LISTENED]->(rec:Music)
WHERE NOT (u)-[:LISTENED]->(rec)
  AND u <> peer
RETURN rec.title AS MusicaRecomendada,
       count(DISTINCT peer) AS UsuariosEmComum,
       sum(l.play_count) AS TotalPlaysDosPares
ORDER BY UsuariosEmComum DESC, TotalPlaysDosPares DESC
LIMIT 10;

// 2. Filtragem Baseada em Conteúdo (query_content_based.png)
// "Quais faixas de outros artistas compartilham os mesmos gêneros das músicas que mais escuto?"
MATCH (u:User {name: 'Lucas'})-[l:LISTENED]->(m:Music)-[:BELONGS_TO]->(g:Genre)<-[:BELONGS_TO]-(rec:Music)<-[:PERFORMED]-(ar:Artist)
WHERE NOT (u)-[:LISTENED]->(rec)
  AND NOT (u)-[:FOLLOWS]->(ar)
WITH rec, ar, g, sum(l.play_count) AS AfinidadeGenero
RETURN ar.name AS Artista,
       rec.title AS MusicaRecomendada,
       g.name AS Genero,
       AfinidadeGenero
ORDER BY AfinidadeGenero DESC, rec.title
LIMIT 10;

// 3. Descoberta por Álbum (query_album_rec.png)
// "Quais outras faixas recomendar de um álbum que o usuário já começou a ouvir?"
MATCH (u:User {name: 'Lucas'})-[:LISTENED]->(:Music)<-[:CONTAINS]-(a:Album)-[:CONTAINS]->(rec:Music)
WHERE NOT (u)-[:LISTENED]->(rec)
RETURN a.title AS Album,
       rec.title AS MusicaRecomendada,
       rec.duration AS DuracaoSegundos
ORDER BY a.title, rec.title
LIMIT 15;

// 4. Álbuns mais ouvidos / curtidos (query_top_albums.png)
// "Quais álbuns tiveram o maior engajamento (total de plays e curtidas)?"
MATCH (ar:Artist)-[:RELEASED]->(a:Album)-[:CONTAINS]->(m:Music)
OPTIONAL MATCH (:User)-[l:LISTENED]->(m)
OPTIONAL MATCH (:User)-[k:LIKED]->(m)
RETURN ar.name AS Artista,
       a.title AS Album,
       coalesce(sum(l.play_count), 0) AS TotalPlays,
       count(DISTINCT k) AS TotalCurtidas
ORDER BY TotalPlays DESC, TotalCurtidas DESC
LIMIT 10;

// 5. Artistas mais influentes / populares (query_influence.png)
// "Quais artistas são os mais influentes ou populares na rede?"
MATCH (a:Artist)-[:PERFORMED]->(m:Music)
OPTIONAL MATCH (:User)-[l:LISTENED]->(m)
OPTIONAL MATCH (:User)-[k:LIKED]->(m)
OPTIONAL MATCH (:User)-[f:FOLLOWS]->(a)
RETURN a.name AS Artista,
       coalesce(sum(l.play_count), 0) AS TotalPlays,
       count(DISTINCT k) AS TotalCurtidas,
       count(DISTINCT f) AS TotalSeguidores
ORDER BY TotalPlays DESC, TotalCurtidas DESC
LIMIT 10;

// 6. Similaridade de Gosto Musical — Jaccard (query_similarity.png)
// "Quais usuários têm o gosto musical mais parecido com o meu?"
MATCH (u1:User {name: 'Lucas'})-[:LISTENED]->(m:Music)<-[:LISTENED]-(u2:User)
WHERE u1 <> u2
WITH u1, u2, count(DISTINCT m) AS intersecao
MATCH (u1)-[:LISTENED]->(m1:Music)
WITH u1, u2, intersecao, count(DISTINCT m1) AS total_u1
MATCH (u2)-[:LISTENED]->(m2:Music)
WITH u1, u2, intersecao, total_u1, count(DISTINCT m2) AS total_u2
WITH u1, u2, intersecao, (total_u1 + total_u2 - intersecao) AS uniao
RETURN u1.name AS Usuario,
       u2.name AS UsuarioSimilar,
       round(toFloat(intersecao) / uniao, 4) AS SimilaridadeJaccard
ORDER BY SimilaridadeJaccard DESC
LIMIT 10;

// 7. "Tribos" Musicais por Gênero Dominante (query_tribes.png)
// "Quais tribos musicais emergem naturalmente na plataforma?"
MATCH (u:User)-[l:LISTENED]->(:Music)-[:BELONGS_TO]->(g:Genre)
WITH u, g, sum(l.play_count) AS plays
ORDER BY u.name, plays DESC
WITH u, collect(g.name)[0] AS GeneroPrincipal
RETURN GeneroPrincipal AS Tribo,
       count(u) AS QtdUsuarios,
       collect(u.name)[0..8] AS ExemplosDeUsuarios
ORDER BY QtdUsuarios DESC;

// 8. Menor Caminho / Shortest Path (query_shortest_path.png)
// "Qual é a menor conexão entre um usuário e uma música desconhecida?"
MATCH (u:User {name: 'Lucas'}), (m:Music {title: 'Bohemian Rhapsody'})
MATCH p = shortestPath((u)-[*..6]-(m))
RETURN p;
