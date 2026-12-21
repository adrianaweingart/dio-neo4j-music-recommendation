// =====================================================================
// PARTE 1: QUERIES BASEADAS EM RELACIONAMENTOS (CYPHER PURO)
// =====================================================================

// 1.1 Filtragem Colaborativa (query_collaborative.png)
// "Quais músicas os usuários que curtiram as mesmas faixas que eu também escutaram (e que eu ainda não ouvi)?"
MATCH (u:User {name: 'Lucas'})-[:LIKED]->(m:Music)<-[:LIKED]-(peer:User)-[l:LISTENED]->(rec:Music)
WHERE NOT (u)-[:LISTENED]->(rec)
  AND u <> peer
RETURN rec.title AS MusicaRecomendada,
       count(DISTINCT peer) AS UsuariosEmComum,
       sum(l.play_count) AS TotalPlaysDosPares
ORDER BY UsuariosEmComum DESC, TotalPlaysDosPares DESC
LIMIT 10;

// 1.2 Filtragem Baseada em Conteúdo (query_content_based.png)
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

// 1.3 Descoberta por Álbum (query_album_rec.png)
// "Quais outras faixas recomendar de um álbum que o usuário já começou a ouvir?"
MATCH (u:User {name: 'Lucas'})-[:LISTENED]->(:Music)<-[:CONTAINS]-(a:Album)-[:CONTAINS]->(rec:Music)
WHERE NOT (u)-[:LISTENED]->(rec)
RETURN a.title AS Album,
       rec.title AS MusicaRecomendada,
       rec.duration AS DuracaoSegundos
ORDER BY a.title, rec.title
LIMIT 15;

// 1.4 Álbuns mais ouvidos / curtidos (query_top_albums.png)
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


// =====================================================================
// PARTE 2: GRAPH DATA SCIENCE (GDS)
// =====================================================================

// 2.0 Projeção do Grafo em Memória (User <-> Music com peso de play_count)
// Remova caso já exista de uma execução anterior:
CALL gds.graph.drop('music_graph', false);

CALL gds.graph.project(
  'music_graph',
  ['User', 'Music', 'Artist'],
  {
    LISTENED: {
      orientation: 'NATURAL',
      properties: 'play_count'
    },
    LIKED: {
      orientation: 'NATURAL',
      properties: 'rating'
    },
    FOLLOWS: {
      orientation: 'NATURAL'
    },
    PERFORMED: {
      orientation: 'REVERSE'
    }
  }
);

// 2.1 Centralidade — PageRank (gds_pagerank.png)
// "Quais músicas ou artistas são os mais influentes da rede?"
CALL gds.pageRank.stream('music_graph', {
  maxIterations: 20,
  dampingFactor: 0.85,
  relationshipTypes: ['LISTENED', 'LIKED', 'FOLLOWS']
})
YIELD nodeId, score
WITH gds.util.asNode(nodeId) AS n, score
WHERE n:Music OR n:Artist
RETURN labels(n)[0] AS Tipo,
       coalesce(n.title, n.name) AS Nome,
       round(score, 4) AS PageRankScore
ORDER BY PageRankScore DESC
LIMIT 15;

// 2.2 Similaridade — Node Similarity (gds_similarity.png)
// "Quais usuários têm o gosto musical mais parecido com o meu?"
// Projeção bipartida focada em User -> Music para comparação limpa
CALL gds.graph.drop('user_music_sim', false);
CALL gds.graph.project(
  'user_music_sim',
  ['User', 'Music'],
  {
    LISTENED: {orientation: 'NATURAL'}
  }
);

CALL gds.nodeSimilarity.stream('user_music_sim', {
  topK: 5
})
YIELD node1, node2, similarity
WITH gds.util.asNode(node1) AS u1, gds.util.asNode(node2) AS u2, similarity
WHERE u1.name = 'Lucas'
RETURN u1.name AS Usuario,
       u2.name AS UsuarioSimilar,
       round(similarity, 4) AS SimilaridadeJaccard
ORDER BY SimilaridadeJaccard DESC;

// 2.3 Comunidades — Louvain (gds_louvain.png)
// "Quais 'tribos' ou clusters musicais emergem naturalmente na plataforma?"
// Usando projeção não-direcionada (UNDIRECTED) para detectar comunidades musicais
CALL gds.graph.drop('community_graph', false);
CALL gds.graph.project(
  'community_graph',
  ['User', 'Music'],
  {
    LISTENED: {orientation: 'UNDIRECTED'}
  }
);

CALL gds.louvain.stream('community_graph')
YIELD nodeId, communityId
WITH communityId, gds.util.asNode(nodeId) AS n
WHERE n:User
RETURN communityId AS TriboID,
       count(n) AS QtdUsuarios,
       collect(n.name)[0..8] AS ExemplosDeUsuarios
ORDER BY QtdUsuarios DESC;

// 2.4 Caminhos — Shortest Path (gds_shortest_path.png)
// "Qual é a menor conexão entre dois artistas ou entre um usuário e uma música desconhecida?"
MATCH (u:User {name: 'Lucas'}), (m:Music {title: 'Bohemian Rhapsody'})
MATCH p = shortestPath((u)-[*..6]-(m))
RETURN p;

// Exemplo extra: Menor caminho entre dois artistas de gêneros diferentes
MATCH (a1:Artist {name: 'Pink Floyd'}), (a2:Artist {name: 'Miles Davis'})
MATCH p = shortestPath((a1)-[*..6]-(a2))
RETURN p;
