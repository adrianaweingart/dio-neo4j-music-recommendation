# Graph-Based Music Recommendation System (Neo4j & Cypher)

Graph-based music recommendation system built with **Neo4j**, **Cypher**, and the **Graph Data Science (GDS)** library as the final project for the **DIO Neo4j Professional Certification** bootcamp.

Inspired by the official [Neo4j Recommendations Graph Example](https://github.com/neo4j-graph-examples/recommendations/tree/main), this project adapts collaborative filtering, content-based filtering, and graph algorithms to the music domain using a realistic synthetic dataset.

---

## 🎯 Project Context & Why Graphs?

Traditional relational databases struggle with multi-hop recommendation queries (e.g., *"users who liked the same songs as me also listened to..."*) due to expensive `JOIN` operations. In a **graph database**, relationships are first-class citizens, making real-time traversals, similarity calculations, and community detection both intuitive and performant.

---

## 🕸️ Graph Data Model

![Graph Schema](images/dio-neo4j-music-recommendation-graph.png)

### Reference Cypher Pattern (Arrows.app)
Below is the `MERGE` pattern exported directly from **Arrows.app**, illustrating the full graph schema at a glance:

```cypher
MERGE (n0:User {id: "", name: "", age: "", country: ""})-[:LIKED {timestamp: "", rating: ""}]->(n2:Music {id: "", title: "", duration: "", release_year: ""})<-[:LISTENED {play_count: "", last_listened: ""}]-(n0)-[:FOLLOWS {since: ""}]->(n1:Artist {id: "", name: ""})-[:PERFORMED]->(n2)-[:BELONGS_TO]->(:Genre {name: ""})
MERGE (n1)-[:RELEASED]->(:Album {id: "", title: "", release_year: ""})-[:CONTAINS]->(n2)
```



### Nodes (Labels)
* `(:User {id, name, age, country})`
* `(:Music {id, title, duration, release_year})`
* `(:Album {id, title, release_year})`
* `(:Artist {id, name})`
* `(:Genre {name})`

### Relationships
* `(:User)-[:LISTENED {play_count, last_listened}]->(:Music)`
* `(:User)-[:LIKED {rating, timestamp}]->(:Music)`
* `(:User)-[:FOLLOWS {since}]->(:Artist)`
* `(:Artist)-[:PERFORMED]->(:Music)`
* `(:Artist)-[:RELEASED]->(:Album)`
* `(:Album)-[:CONTAINS]->(:Music)`
* `(:Music)-[:BELONGS_TO]->(:Genre)`

---

## 📊 Dataset

The synthetic dataset (`data/`) was generated with Python (`pandas` & `numpy`) using real artists, albums, and tracks across 8 genres, combined with 60 simulated users distributed across **4 musical tribes** (75% affinity to their core genres and 25% cross-genre listening):
* **Rock / Metal**
* **Indie / Electronic**
* **Pop / Hip-Hop**
* **MPB / Jazz**

| File | Description | Records | Columns |
| :--- | :--- | ---: | :--- |
| `genres.csv` | Musical genres | 8 | `name` |
| `artists.csv` | Real artists (Rock, Pop, MPB, Rap, Jazz, Metal, etc.) | 39 | `id, name` |
| `albums.csv` | Classic and contemporary albums | 42 | `id, title, release_year, artist_id` |
| `musics.csv` | Tracks with real duration (in seconds) | 212 | `id, title, duration, release_year, album_id, artist_id, genre` |
| `users.csv` | Synthetic users | 60 | `id, name, age, country` |
| `listened.csv` | Listening history (`:LISTENED`) | 1,454 | `user_id, music_id, play_count, last_listened` |
| `liked.csv` | Likes and ratings 1–5 (`:LIKED`) | 771 | `user_id, music_id, rating, timestamp` |
| `follows.csv` | Followed artists (`:FOLLOWS`) | 283 | `user_id, artist_id, since` |

---

## 📂 Repository Structure

```text
neo4j-music-recommendation/
├── README.md        # Project documentation
├── data/            # 8 CSV files for import
├── cypher/          # Data loading scripts (load_data.cypher) and recommendation/GDS queries
└── images/          # Screenshots of schema and Neo4j Browser/Bloom visualizations
```

---

## 🚀 How to Run

1. Create a Neo4j instance (Neo4j Desktop or Neo4j AuraDB) with the Graph Data Science (GDS) plugin enabled.
2. Copy the CSV files from `data/` into your Neo4j database's `import/` folder (or host them via raw GitHub URLs for `LOAD CSV`).
3. Run the load script `cypher/load_data.cypher` to create uniqueness constraints and import all nodes and relationships.
4. Explore the recommendations by running the queries in `cypher/` and viewing the graph results in Neo4j Browser or Bloom.

---
> **Note (Work in Progress):**
> All Cypher scripts, GDS projections, uniqueness constraints, and the synthetic dataset are complete and ready to run. Screenshots from Neo4j Browser/Bloom will be uploaded to `images/` in a follow-up update, as my current environment does not allow access to Neo4j AuraDB.
---

## ❓ Business Questions & Results

1. Relationship-Based Queries (Cypher)
- Collaborative Filtering: Which tracks did users who liked the same songs as me also listen to (that I haven't heard yet)?
- Content-Based Filtering: Which tracks by other artists share the same genres as the songs I listen to the most?
- Album Discovery: Which other tracks can be recommended from an album the user has already started listening to?
- Top Albums: Which albums achieved the highest engagement (total plays and likes)?

2. Graph Data Science (GDS)
- Centrality — PageRank: Which artists or tracks are the most influential in the network?
- Similarity — Node Similarity: Which users have the most similar musical taste to mine?
- Communities — Louvain: Which musical "tribes" or clusters naturally emerge on the platform?
- Pathfinding — Shortest Path: What is the shortest connection between two artists, or between a user and an undiscovered track (explainable recommendations)?

---

## Architectural Decisions

### Modeling Decision: Why the `:Album` Node?

Following a **query-driven modeling** approach, the `:Album` node was included alongside `:User`, `:Music`, `:Artist`, and `:Genre` because two core business questions rely directly on it:
1. Recommending unlistened tracks from an album the user has already started listening to.
2. Ranking the most successful albums by aggregated plays and likes.

### Architectural Note (Idempotent Loading Best Practice):

While MERGE was chosen over CREATE (which duplicates data on re-runs) and MATCH (which only queries existing data), the chained pattern above is best suited as a schema blueprint or for inserting a single test record. For bulk importing the 8 CSV files, matching on all properties at once can create duplicates if any single property changes (e.g., an updated play_count). In cypher/load_data.cypher, I follow Neo4j best practices: creating uniqueness constraints, running MERGE strictly on each node's unique key (id or name), and populating remaining attributes with SET.

---

## 🛠️ Challenges & Troubleshooting

<tbc>

---

## 📄 License

This project is licensed under the MIT License.

---
